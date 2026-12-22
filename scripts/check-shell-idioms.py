#!/usr/bin/env python3
"""
File: scripts/check-shell-idioms.py
Purpose: Lint every shell script under scripts/ for mistakes that pass on the
         machine they were written on and fail elsewhere:
           - `sed -i ''`     BSD only; GNU sed reads '' as the script
           - `stat -f %m`    with the space, GNU stat prints a filesystem block
           - a [...] bracket holding a multi-byte character: under LC_ALL=C it
             matches single bytes
           - a suite in scripts/tests/ that copies scripts/hooks into a sandbox
             without `unset WORKSPACE_ROOT`: under `plan.sh verify` its hooks
             write to the real checkout
         Comment lines are ignored. A bracket holding a quote or a space is
         taken for JSON or prose, not a pattern.
         Exit 0 when clean, 1 with one `file:line: problem - fix` line per hit.
See: docs/operational-knowledge.md → "BSD-only idioms pass on macOS",
     "`plan.sh verify` exports `WORKSPACE_ROOT`"
Test: scripts/tests/test-check-shell-idioms.py

Usage: scripts/check-shell-idioms.py [workspace-root]
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

IDIOMS = [
    (re.compile(r"""\bsed\s+(?:-\S+\s+)*-i\s+(?:''|"")"""),
     "`sed -i ''` is BSD-only - use `sed -i.bak ... && rm -f file.bak`"),
    (re.compile(r"""\bstat\s+(?:-\S+\s+)*-f\s+['"]?%"""),
     "`stat -f %x` misfires on GNU - drop the space (`stat -f%x`)"),
    (re.compile(r"""\[[^]\s"']*[^\x00-\x7f][^]\s"']*\]"""),
     "multi-byte character in a [...] bracket breaks under LC_ALL=C - use (a|b)"),
]
COPIES_HOOKS = re.compile(r"\bcp\b.*scripts/hooks")
UNSETS_ROOT = re.compile(r"\bunset\b.*\bWORKSPACE_ROOT\b")


def is_shell(path: Path) -> bool:
    if path.suffix == ".sh":
        return True
    if path.suffix:
        return False
    with path.open("rb") as f:
        return re.match(rb"#!.*\b(ba|z)?sh\b", f.readline()) is not None


def main() -> int:
    root = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent
    files = [p for p in sorted((root / "scripts").rglob("*")) if p.is_file() and is_shell(p)]
    if not files:
        print(f"check-shell-idioms: no shell scripts under {root}/scripts", file=sys.stderr)
        return 1
    hits = []
    for path in files:
        rel = path.relative_to(root).as_posix()
        text = path.read_text(encoding="utf-8", errors="replace")
        code = [(n, line) for n, line in enumerate(text.splitlines(), 1)
                if not line.lstrip().startswith("#")]
        for n, line in code:
            hits += [f"{rel}:{n}: {why}" for rx, why in IDIOMS if rx.search(line)]
        if rel.startswith("scripts/tests/"):
            copy = next((n for n, line in code if COPIES_HOOKS.search(line)), None)
            if copy and not any(UNSETS_ROOT.search(line) for _, line in code):
                hits.append(f"{rel}:{copy}: copies scripts/hooks into a sandbox but keeps an inherited "
                            "WORKSPACE_ROOT - add `unset WORKSPACE_ROOT` near the top")
    for h in hits:
        print(h, file=sys.stderr)
    print(f"check-shell-idioms: {len(files)} shell scripts, {len(hits)} problem(s)")
    return 1 if hits else 0


if __name__ == "__main__":
    sys.exit(main())
