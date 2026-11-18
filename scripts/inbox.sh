#!/usr/bin/env bash
# File: scripts/inbox.sh
# Purpose: The one writer of a work item's inbox, work/<item>/inbox/<id>.md:
#          one file per entry (a steer, review or note) left by a helper
#          session for the item's loop owner. Helpers `add`; the owner `list`s,
#          acts, then closes each entry with `done` or `decline`, which appends
#          a disposition line and moves it to inbox/done/. Entries are tracked
#          in git. `add` writes a git-ignored temp file (.tmp-<id>.md) inside
#          inbox/ and hard-links it to <id>.md, which fails rather than
#          overwrite; no lock, since helpers only ever create new files.
#          The workspace root resolves through the git common dir, so a run
#          from a worktree writes to the main checkout's inbox.
#          Id: <UTC yyyymmddThhmmssZ>-<first 8 chars of session id>-<4 hex>.
#          INBOX_NOW (yyyymmddThhmmssZ) pins the clock; tests only.
#          `brief` prints the helper rules (helper_brief, the one copy);
#          `helper` gives a helper its own git worktree at
#          .worktrees/helper-<item>/ (git-ignored), detached at the main
#          checkout's HEAD; a worktree with local changes is never touched.
#          Reference: docs/inbox.md. Spec: work/concurrent-sessions/spec.md
#          S1-S3, S6, S10, S11. Test: scripts/tests/test-inbox.sh.
# Exit:    0 OK; 2 usage (unknown verb or flag, missing argument, bad kind);
#          3 not found (no work/<item>/, or no pending entry with that id);
#          4 write failed (could not create the entry or move it, or could
#          not create or update the helper worktree).
set -u
export LC_ALL=C   # ids sort oldest first byte-wise

usage() {
  cat <<'INBOX_HELP'
inbox.sh - a work item's inbox: notes from helper sessions to the loop owner

USAGE
  scripts/inbox.sh add --project <item> --kind steer|review|note <text>
        write one entry; prints its id
  scripts/inbox.sh list --project <item> [--all]
        pending entries, oldest first, each under a "== <id> [pending]"
        line; --all adds closed ones from inbox/done/
  scripts/inbox.sh done --project <item> <id> --session <n> --note <text>
        owner only, after acting on it: append "done: #<n> — <text>" and
        move the entry to inbox/done/
  scripts/inbox.sh decline --project <item> <id> --session <n> --note <text>
        as done, with a "declined: #<n> — <text>" line
  scripts/inbox.sh count --project <item>
        number of pending entries
  scripts/inbox.sh brief <item>
        print the helper brief: the (advisory) rules for a helper session
  scripts/inbox.sh helper <item>
        make or refresh the helper's own worktree at
        .worktrees/helper-<item>/ (detached at the main checkout's HEAD;
        left alone if it has local changes); prints its path and the brief
  scripts/inbox.sh --help
        show this text

KINDS  steer (change what the loop does next), review (a finding on
       finished work), note (information only)

EXIT   0 OK; 2 usage; 3 no such work item or pending entry; 4 write failed
       (entry, or helper worktree)

Reference: docs/inbox.md
INBOX_HELP
}

die() { echo "inbox: $2" >&2; exit "$1"; }

# Same resolution as context-budget.sh: the main checkout owns coordination
# state, so every worktree converges on it.
resolve_workspace_root() {  # $1 = script-relative candidate root
  local root common repo
  root="$(cd "$1" && pwd -P)"
  if common="$(git -C "$root" rev-parse --git-common-dir 2>/dev/null)"; then
    case "$common" in /*) : ;; *) common="$root/$common" ;; esac
    repo="$(cd "$common/.." 2>/dev/null && pwd -P)"
    if [ -n "$repo" ] && [ -f "$repo/scripts/inbox.sh" ]; then
      printf '%s' "$repo"; return
    fi
  fi
  printf '%s' "$root"
}
WORKSPACE_ROOT="$(resolve_workspace_root "$(dirname "$0")/..")"

# "<runtime> <session id>" for the calling session; "manual manual" outside one.
session_identity() {
  if   [ -n "${CLAUDE_CODE_SESSION_ID:-}" ];   then echo "claude $CLAUDE_CODE_SESSION_ID"
  elif [ -n "${CODEX_THREAD_ID:-}" ];          then echo "codex $CODEX_THREAD_ID"
  elif [ -n "${COPILOT_AGENT_SESSION_ID:-}" ]; then echo "copilot $COPILOT_AGENT_SESSION_ID"
  elif [ -n "${OPENCODE_SESSION_ID:-}" ];      then echo "opencode $OPENCODE_SESSION_ID"
  else echo "manual manual"; fi
}

# The helper brief (S6). The only copy: `brief` and `helper` print it, and
# register's refusals point here.
helper_brief() {  # $1 = item
  cat <<INBOX_BRIEF
HELPER BRIEF — you are a helper on $1, not its owner.

These rules are advisory: on most runtimes nothing stops a helper from
writing other files. Only register refuses a helper (while a supervisor
runs). Keep to them.

  - Read anything.
  - Do not follow work/$1/next-session.md; it belongs to the loop.
  - Do not run: context-budget.sh register --project, launch-next-session.sh,
    session-loop.sh, plan.sh state verbs (start, done, block, drop, add,
    note, sync, new), context-budget.sh close|release, git add|commit.
  - Work in the checkout scripts/inbox.sh helper $1 gives you
    (.worktrees/helper-$1/), not in the main checkout.
  - Write only with scripts/inbox.sh add:
      scripts/inbox.sh add --project $1 --kind steer|review|note "<text>"
  - Read code in the main checkout ($WORKSPACE_ROOT): your worktree
    may be behind.
  - Check the loop: scripts/context-budget.sh supervised --project $1

Gemini limit: Gemini CLI uses one fixed session id, so it cannot tell a
helper from an owner. Do not run a Gemini helper next to a Gemini owner.

Reference: docs/inbox.md
INBOX_BRIEF
}

[ $# -gt 0 ] || { usage >&2; exit 2; }
VERB="$1"; shift
case "$VERB" in
  -h|--help|help) usage; exit 0 ;;
  add|list|done|decline|count|brief|helper) ;;
  *) die 2 "unknown verb: $VERB (see --help)" ;;
esac

PROJECT=""; KIND=""; SESSION=""; NOTE=""; ALL=0; ARGS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --project|--kind|--session|--note)
      [ $# -ge 2 ] || die 2 "$1 needs a value"
      case "$1" in
        --project) PROJECT="$2" ;; --kind) KIND="$2" ;;
        --session) SESSION="$2" ;; --note) NOTE="$2" ;;
      esac
      shift 2 ;;
    --all) ALL=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --*) die 2 "unknown flag: $1" ;;
    *) ARGS+=("$1"); shift ;;
  esac
done

# brief and helper take the item as their one argument (--project works too).
case "$VERB" in brief|helper)
  if [ -z "$PROJECT" ] && [ "${#ARGS[@]}" -eq 1 ]; then PROJECT="${ARGS[0]}"; ARGS=(); fi ;;
esac
[ -n "$PROJECT" ] || die 2 "$VERB needs --project <item>"
case "$PROJECT" in */*|.*) die 2 "bad --project: $PROJECT" ;; esac
ITEM_DIR="$WORKSPACE_ROOT/work/$PROJECT"
[ -d "$ITEM_DIR" ] || die 3 "no work item: work/$PROJECT/"
BOX="$ITEM_DIR/inbox"

pending_files() { local f; for f in "$BOX"/*.md; do [ -f "$f" ] && echo "$f"; done; }

case "$VERB" in
  brief)
    helper_brief "$PROJECT"
    exit 0 ;;

  helper)
    wt="$WORKSPACE_ROOT/.worktrees/helper-$PROJECT"
    head="$(git -C "$WORKSPACE_ROOT" rev-parse --verify -q HEAD)" \
      || die 4 "the main checkout has no HEAD commit"
    if [ -e "$wt" ]; then
      [ "$(git -C "$wt" rev-parse --show-toplevel 2>/dev/null)" = "$wt" ] \
        || die 4 "$wt exists but is not a git worktree; move it aside"
      if [ -n "$(git -C "$wt" status --porcelain)" ]; then
        echo "inbox: $wt has local changes; left alone at $(git -C "$wt" rev-parse --short HEAD) (main is at $(git -C "$WORKSPACE_ROOT" rev-parse --short HEAD))"
      elif [ "$(git -C "$wt" rev-parse HEAD)" != "$head" ]; then
        git -C "$wt" checkout -q --detach "$head" || die 4 "cannot move $wt to $head"
        echo "inbox: moved $wt to the main checkout's HEAD"
      fi
    else
      git -C "$WORKSPACE_ROOT" worktree prune 2>/dev/null
      mkdir -p "$WORKSPACE_ROOT/.worktrees" || die 4 "cannot create .worktrees/"
      git -C "$WORKSPACE_ROOT" worktree add -q --detach "$wt" "$head" >/dev/null \
        || die 4 "cannot create worktree $wt"
    fi
    echo "helper worktree: $wt"
    echo "Start the helper session in that directory."
    echo
    helper_brief "$PROJECT"
    exit 0 ;;

  add)
    case "$KIND" in steer|review|note) ;; *) die 2 "--kind must be steer, review or note" ;; esac
    TEXT="${ARGS[*]:-}"
    [ -n "$TEXT" ] || die 2 "add needs the entry text"
    read -r runtime sid <<<"$(session_identity)"
    sid8="$(printf '%s' "$sid" | tr -cd 'A-Za-z0-9' | tr 'A-Z' 'a-z' | cut -c1-8)"
    now="${INBOX_NOW:-$(date -u +%Y%m%dT%H%M%SZ)}"
    created="${now:0:4}-${now:4:2}-${now:6:2}T${now:9:2}:${now:11:2}:${now:13:2}Z"
    mkdir -p "$BOX" || die 4 "cannot create work/$PROJECT/inbox/"
    for _ in 1 2 3 4 5 6 7 8; do
      id="$now-$sid8-$(od -An -N2 -tx1 /dev/urandom | tr -d ' \n')"
      tmp="$BOX/.tmp-$id.md"
      printf 'kind: %s\nfrom: %s-%s\ncreated: %s\n\n%s\n' \
        "$KIND" "$runtime" "$sid8" "$created" "$TEXT" > "$tmp" || { rm -f "$tmp"; die 4 "cannot write $tmp"; }
      # ln refuses an existing name, so two adds can never overwrite each other.
      if ln "$tmp" "$BOX/$id.md" 2>/dev/null; then rm -f "$tmp"; echo "$id"; exit 0; fi
      rm -f "$tmp"
    done
    die 4 "could not pick a free id in work/$PROJECT/inbox/" ;;

  list)
    shown=0
    show() { echo "== $(basename "$1" .md) [$2]"; cat "$1"; echo; shown=1; }
    while IFS= read -r f; do show "$f" pending; done < <(pending_files)
    if [ "$ALL" -eq 1 ]; then
      for f in "$BOX"/done/*.md; do [ -f "$f" ] && show "$f" closed; done
    fi
    [ "$shown" -eq 1 ] || echo "inbox: no entries in work/$PROJECT/inbox/" >&2
    exit 0 ;;

  count)
    pending_files | wc -l | tr -d ' '
    exit 0 ;;

  done|decline)
    [ "${#ARGS[@]}" -eq 1 ] || die 2 "$VERB needs exactly one <id>"
    id="${ARGS[0]}"
    case "$id" in */*|.*|"") die 2 "bad id: $id" ;; esac
    [ -n "$SESSION" ] || die 2 "$VERB needs --session <n>"
    [ -n "$NOTE" ] || die 2 "$VERB needs --note <text>"
    src="$BOX/$id.md"
    [ -f "$src" ] || die 3 "no pending entry $id in work/$PROJECT/inbox/"
    label="done"; [ "$VERB" = decline ] && label="declined"
    mkdir -p "$BOX/done" || die 4 "cannot create work/$PROJECT/inbox/done/"
    # Build the closed copy aside, so a failed move leaves the entry untouched.
    tmp="$BOX/.tmp-$id.md"
    { cat "$src" && printf '%s: #%s — %s\n' "$label" "$SESSION" "$NOTE"; } > "$tmp" \
      || { rm -f "$tmp"; die 4 "cannot write $tmp"; }
    mv "$tmp" "$BOX/done/$id.md" || { rm -f "$tmp"; die 4 "cannot move $id to inbox/done/"; }
    rm -f "$src"
    echo "$label $id"
    exit 0 ;;
esac
