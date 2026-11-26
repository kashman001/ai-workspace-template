# 07: --html static board page

**Status:** ready-for-agent
**Spec:** S13
**Blocked by:** 04

**What to build:** `board.sh --html [<path>]` writes a static page on the docs/kit with every column and the needs-me list, to a gitignored default path.

- [ ] Default path is gitignored
- [ ] Page passes `docs/kit/render-check.sh` / `check-links.sh` where applicable
- [ ] Fixture page contains each row and each needs-me entry
