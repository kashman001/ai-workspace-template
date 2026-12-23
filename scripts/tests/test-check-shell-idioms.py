#!/usr/bin/env python3
"""
File: scripts/tests/test-check-shell-idioms.py
Purpose: Prove scripts/check-shell-idioms.py fails on each mistake it exists to
         catch, names the line, and passes the portable spelling. Python, not
         bash, so the bad samples here are not themselves linted.
"""

from __future__ import annotations

import subprocess
import sys
import tempfile
from pathlib import Path

CHECK = Path(__file__).resolve().parent.parent / "check-shell-idioms.py"
HEAD = "#!/usr/bin/env bash\n"
COPY = 'cp "$SRC_ROOT"/scripts/hooks/context-budget-* "$TMP/scripts/hooks/"\n'

# (name, path under scripts/, body, expected rc, text the output must hold)
CASES = [
    ("sed -i ''", "a.sh", "sed -i '' s/a/b/ f\n", 1, "scripts/a.sh:2: `sed -i ''`"),
    ("sed -E -i with double quotes", "a.sh", 'sed -E -i "" s/a/b/ f\n', 1, "scripts/a.sh:2:"),
    ("sed -i.bak", "a.sh", "sed -i.bak s/a/b/ f && rm -f f.bak\n", 0, ""),
    ("stat -f with a space", "a.sh", "stat -f %m f || stat -c %Y f\n", 1, "scripts/a.sh:2: `stat -f %x`"),
    ("stat -f with a quoted format", "a.sh", "stat -f '%m' f\n", 1, "scripts/a.sh:2:"),
    ("stat -f without the space", "a.sh", "stat -f%m f || stat -c %Y f\n", 0, ""),
    ("multi-byte bracket", "a.sh", "grep -E '^[├└]' f\n", 1, "scripts/a.sh:2: multi-byte"),
    ("multi-byte alternation", "a.sh", "grep -E '^(├|└)' f\n", 0, ""),
    ("JSON array with a multi-byte string", "a.sh", """echo '[{"text":"a · b"}]'\n""", 0, ""),
    ("comment naming the idiom", "a.sh", "  # sed -i '' and [├└] are traps\n", 0, ""),
    ("shell script with no extension", "rtool", "sed -i '' s/a/b/ f\n", 1, "scripts/rtool:2:"),
    ("suite copies hooks, keeps the root", "tests/test-a.sh", COPY, 1, "scripts/tests/test-a.sh:2: copies"),
    ("suite only mentions the unset", "tests/test-a.sh", "# unset WORKSPACE_ROOT\n" + COPY, 1, ":3: copies"),
    ("suite unsets another variable", "tests/test-a.sh", "unset WORKSPACE_ROOT_X\n" + COPY, 1, "copies"),
    ("suite copies hooks, unsets the root", "tests/test-a.sh", "unset A WORKSPACE_ROOT\n" + COPY, 0, ""),
    ("suite names a hook without copying", "tests/test-a.sh", "echo scripts/hooks/x.sh\n", 0, ""),
]


def run(root: Path) -> tuple[int, str]:
    p = subprocess.run([sys.executable, str(CHECK), str(root)], capture_output=True, text=True)
    return p.returncode, p.stdout + p.stderr


def main() -> int:
    failed = 0
    for name, rel, body, want_rc, want_text in CASES:
        with tempfile.TemporaryDirectory() as tmp:
            f = Path(tmp) / "scripts" / rel
            f.parent.mkdir(parents=True)
            f.write_text(HEAD + body, encoding="utf-8")
            rc, out = run(Path(tmp))
        good = rc == want_rc and want_text in out
        failed += not good
        print(f"  {'ok' if good else 'FAIL'}: {name}" + ("" if good else f" (rc={rc}, want {want_rc}: {out!r})"))
    with tempfile.TemporaryDirectory() as tmp:
        rc, _ = run(Path(tmp))
        good = rc == 1
        failed += not good
        print(f"  {'ok' if good else 'FAIL'}: nothing to scan is a failure, not a pass")
    print(f"{len(CASES) + 1 - failed} passed, {failed} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
