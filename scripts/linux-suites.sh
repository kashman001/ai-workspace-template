#!/usr/bin/env bash
# File: scripts/linux-suites.sh
# Purpose: Run the test suites on Linux (Docker, ubuntu:24.04) from a Mac or
#          any Docker host — the cross-platform gate: macOS passing proves
#          nothing about GNU tools or byte locales. One line per suite, exit 1
#          if any failed (exit 77 = skip, as in run-checks.sh).
# Usage:   scripts/linux-suites.sh <locale> [test-file ...]
#          locale: C.UTF-8 and POSIX are the two worth running (byte-locale
#          bugs show only under POSIX). Default files: scripts/tests/test-*.sh.
# Notes:   - Ships git-TRACKED files only (git ls-files): `git add` a new file
#            before testing it. Uncommitted edits to tracked files are included.
#          - Runs as the image's non-root `ubuntu` user with USER unset: root in
#            a container can signal pid 1 and write read-only dirs, which breaks
#            tests that rely on those failing.
#          - Slow (~4 min per locale) and needs Docker, so run-checks.sh never
#            runs it; run it by hand before calling a change done.
#          See docs/operational-knowledge.md → "Shell scripts and tests".
set -u

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

usage(){ echo "usage: scripts/linux-suites.sh <locale> [test-file ...]   (e.g. C.UTF-8, POSIX)" >&2; exit 2; }
[ $# -ge 1 ] || usage
loc=$1; shift
for t in "$@"; do [ -f "$t" ] || { echo "linux-suites: no such test file: $t" >&2; usage; }; done
suites="${*:-scripts/tests/test-*.sh}"

command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1 \
  || { echo "linux-suites: Docker is not running (or not installed) — start it and re-run" >&2; exit 1; }

git ls-files -z | COPYFILE_DISABLE=1 tar --no-mac-metadata --no-xattrs --null -T - -cf - 2>/dev/null \
  | docker run --rm -i --init -e LOC="$loc" -e SUITES="$suites" ubuntu:24.04 bash -c '
export DEBIAN_FRONTEND=noninteractive; apt-get update -qq >/dev/null && apt-get install -y -qq git jq procps python3 rsync >/dev/null 2>&1
mkdir /w && cd /w && tar xf - 2>/dev/null && chown -R ubuntu /w
su ubuntu -s /bin/bash -c "export LANG=\$LOC LC_ALL=\$LOC; unset USER; cd /w && git init -q -b main && git -c user.email=t@t -c user.name=t add -A >/dev/null && git -c user.email=t@t -c user.name=t commit -qm x
f=0
for t in \$SUITES; do r=\$(timeout 300 bash \$t 2>&1); rc=\$?; s=\$(printf \"%s\n\" \"\$r\" | grep -E \"passed=|PASS|FAIL|passed,\" | tail -1); printf \"%-55s rc=%s %s\n\" \"\$t\" \"\$rc\" \"\$s\"; case \$rc in 0|77) ;; *) f=1 ;; esac; done
exit \$f"'
