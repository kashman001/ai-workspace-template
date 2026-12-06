#!/usr/bin/env python3
"""
File: scripts/setup-vscode-rules.py
Purpose: Add the workspace's Copilot terminal auto-approve rules to your VS Code
         USER settings.json. VS Code ignores chat.tools.terminal.autoApprove in
         workspace settings, so .vscode/settings.json only carries a reference
         copy; this copies the missing rules from it into User settings.
Usage:   scripts/setup-vscode-rules.py [--dry-run] [--settings PATH]
         --dry-run   list what would be added; write nothing. Exit 3 when rules
                     are missing, 0 when up to date.
         --settings  target this file instead of the default VS Code (and
                     VS Code Insiders) User settings for this OS; under WSL,
                     also the Windows-side ones (%APPDATA%).
Exit:    0 done or nothing to do (also: no VS Code user dir found), 1 a target
         could not be parsed, has a non-object autoApprove value, or changed
         while being updated (left as it was),
         2 bad arguments, 3 dry-run with rules missing.
Safety:  User settings apply to EVERY folder VS Code opens — a rule such as
         scripts/plan.sh also approves a same-named script in another repo.
         Only missing rules are added; existing entries (including a rule you
         set to false) are never changed. Comments are kept: rules are inserted
         as text, not by re-serializing the file. A timestamped backup is
         written before any change. A symlinked settings.json stays a link; the
         file's mode is kept. scripts/setup.sh offers this (y/N).
         No auto-approve rule covers this script (copilot_no_rule in
         scripts/lib/copilot-rules.sh): an agent running it is always asked.
See: docs/context-budget.md → Copilot permission rules.
"""
import json, os, re, shutil, subprocess, sys, tempfile, time

KEY = "chat.tools.terminal.autoApprove"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def tokenize(text):
    """JSONC → significant tokens (kind, text, start, end); comments dropped."""
    toks, i, n = [], 0, len(text)
    while i < n:
        c = text[i]
        if c.isspace():
            i += 1
        elif text.startswith("//", i):
            j = text.find("\n", i)
            i = n if j < 0 else j
        elif text.startswith("/*", i):
            j = text.find("*/", i + 2)
            if j < 0:
                raise ValueError("unterminated /* comment")
            i = j + 2
        elif c == '"':
            j = i + 1
            while j < n and text[j] != '"':
                j += 2 if text[j] == "\\" else 1
            if j >= n:
                raise ValueError("unterminated string")
            toks.append(("str", text[i:j + 1], i, j + 1))
            i = j + 1
        elif c in "{}[]:,":
            toks.append((c, c, i, i + 1))
            i += 1
        else:
            m = re.compile(r"[^\s{}\[\]:,\"/]+").match(text, i)
            if not m:
                raise ValueError(f"unexpected {c!r} at offset {i}")
            toks.append(("lit", m.group(0), i, m.end()))
            i = m.end()
    return toks


def parse(toks):
    """Tokens → Python value, dropping trailing commas the way VS Code allows."""
    keep = [t for k, t in enumerate(toks)
            if not (t[0] == "," and k + 1 < len(toks) and toks[k + 1][0] in "}]")]
    return json.loads("".join(t[1] for t in keep))


def matching_close(toks, k):
    depth = 0
    for j in range(k, len(toks)):
        if toks[j][0] in "{[":
            depth += 1
        elif toks[j][0] in "}]":
            depth -= 1
            if depth == 0:
                return j
    raise ValueError("unbalanced brackets")


def entries(rules, indent):
    return ",\n".join(f"{indent}{json.dumps(r)}: true" for r in rules)


def merge(text, rules):
    """Return (new_text, added, kept_false). Raises ValueError on bad input."""
    if not text.strip():
        text = "{}\n"
    toks = tokenize(text)
    if not toks:                          # comments only: an empty object
        text += "\n{}\n"
        toks = tokenize(text)
    data = parse(toks)
    if not isinstance(data, dict) or toks[0][0] != "{":
        raise ValueError("top level is not an object")
    cur = data.get(KEY)
    if cur is not None and not isinstance(cur, dict):
        raise ValueError(f"{KEY} is not an object")
    cur = cur or {}
    missing = [r for r in rules if r not in cur]
    kept = [r for r in rules if r in cur and cur[r] is not True]
    if not missing:
        return text, [], kept
    top_close = matching_close(toks, 0)
    # Find KEY among the top-level members (depth 1).
    k, depth, at = 1, 1, None
    while k < top_close:
        t = toks[k]
        if depth == 1 and t[0] == "str" and toks[k + 1][0] == ":" and json.loads(t[1]) == KEY:
            at = k
        if t[0] in "{[":
            depth += 1
        elif t[0] in "}]":
            depth -= 1
        k += 1
    if at is not None:
        ob = at + 2                       # the value's "{"
        empty = toks[ob + 1][0] == "}"
        pos = toks[ob][3]
        ins = "\n" + entries(missing, "    ") + ("" if empty else ",")
        if empty:
            ins += "\n  "
    else:
        last = toks[top_close - 1]
        pos = last[3]
        comma = "" if last[0] in "{," else ","
        block = f'{comma}\n  {json.dumps(KEY)}: {{\n{entries(missing, "    ")}\n  }}'
        ins = block + ("\n" if last[0] == "{" else "")
    new = text[:pos] + ins + text[pos:]
    after = parse(tokenize(new)).get(KEY, {})
    if any(after.get(r) is not True for r in missing):
        raise ValueError("internal error: merge did not take; file left untouched")
    return new, missing, kept


def default_targets():
    home = os.path.expanduser("~")
    if sys.platform == "darwin":
        base = os.path.join(home, "Library", "Application Support")
    elif sys.platform.startswith("win"):
        base = os.environ.get("APPDATA") or os.path.join(home, "AppData", "Roaming")
    else:
        base = os.environ.get("XDG_CONFIG_HOME") or os.path.join(home, ".config")
    bases = [base]
    win = wsl_appdata()
    if win:
        bases.append(win)
    out = []
    for b in bases:
        for app in ("Code", "Code - Insiders"):
            user = os.path.join(b, app, "User")
            if os.path.isdir(user):
                out.append(os.path.join(user, "settings.json"))
    return out


def wsl_appdata():
    """Under WSL, the Windows %APPDATA% as a Linux path: VS Code on Windows
    (Remote-WSL included) keeps its User settings there. None elsewhere."""
    if not os.environ.get("WSL_DISTRO_NAME") or not shutil.which("cmd.exe"):
        return None
    try:
        win = subprocess.run(["cmd.exe", "/c", "echo %APPDATA%"], capture_output=True,
                             text=True, timeout=10, cwd="/").stdout.strip()
        if not win or "%" in win:
            return None
        path = subprocess.run(["wslpath", win], capture_output=True, text=True,
                              timeout=10).stdout.strip()
    except (OSError, subprocess.SubprocessError):
        return None
    return path or None


def read_text(path):
    """UTF-8 (a BOM is accepted and dropped); line endings kept as they are."""
    with open(path, encoding="utf-8-sig", newline="") as f:
        return f.read()


def write_settings(path, original, new):
    """Replace the file the path resolves to (a symlink stays a symlink), with its
    mode kept, unless it changed since it was read (VS Code saved meanwhile)."""
    real = os.path.realpath(path)
    fd, tmp = tempfile.mkstemp(dir=os.path.dirname(real), prefix=".settings.json.",
                               suffix=".tmp-setup-vscode-rules")
    try:
        with os.fdopen(fd, "w", encoding="utf-8", newline="") as f:
            f.write(new)
        if os.path.exists(real):
            shutil.copymode(real, tmp)
        if (read_text(real) if os.path.exists(real) else "") != original:
            raise ValueError("it changed while being updated — run again")
        os.replace(tmp, real)
    except BaseException:
        if os.path.exists(tmp):
            os.unlink(tmp)
        raise


def reference_rules():
    ref = parse(tokenize(read_text(os.path.join(ROOT, ".vscode", "settings.json"))))
    return [r for r, v in ref.get(KEY, {}).items() if v is True]


def main(argv):
    dry, targets, args = False, [], list(argv)
    while args:
        a = args.pop(0)
        if a == "--dry-run":
            dry = True
        elif a == "--settings" and args:
            targets.append(args.pop(0))
        elif a in ("-h", "--help"):
            print(__doc__.strip())
            return 0
        else:
            print(f"setup-vscode-rules: unknown argument {a!r}", file=sys.stderr)
            return 2
    targets = targets or default_targets()
    if not targets:
        print("setup-vscode-rules: no VS Code user settings directory found — skipping")
        return 0
    rules = reference_rules()
    rc = 0
    for path in targets:
        text = read_text(path) if os.path.exists(path) else ""
        try:
            new, added, kept = merge(text, rules)
        except (ValueError, json.JSONDecodeError) as e:
            print(f"setup-vscode-rules: {path}: cannot update ({e}) — left untouched; "
                  f"add the rules from .vscode/settings.json by hand", file=sys.stderr)
            rc = 1
            continue
        for r in kept:
            print(f"setup-vscode-rules: {path}: keeping your setting for {r}")
        if not added:
            print(f"setup-vscode-rules: {path}: up to date")
            continue
        if dry:
            print(f"setup-vscode-rules: {path}: would add {len(added)} rule(s):")
            for r in added:
                print(f"    {r}")
            rc = rc or 3
            continue
        if os.path.exists(path):
            bak = f"{path}.bak-{time.strftime('%Y%m%d%H%M%S')}"
            shutil.copy2(path, bak)
            print(f"setup-vscode-rules: backup {bak}")
        try:
            write_settings(path, text, new)
        except (OSError, ValueError) as e:
            print(f"setup-vscode-rules: {path}: not updated ({e})", file=sys.stderr)
            rc = 1
            continue
        print(f"setup-vscode-rules: {path}: added {len(added)} rule(s)")
    return rc


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
