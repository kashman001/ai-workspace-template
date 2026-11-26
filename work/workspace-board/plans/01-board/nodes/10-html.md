---
id: 10-html
title: Ticket 07 — --html static board page
status: done
kind: work
wave: 4
blocked_by: [08-needs-me]
sessions: [4]
---

## Goal

Ticket: issues/07-html.md
Spec: S13

`board.sh --html [<path>]` writes a static page on the docs/kit with every column and the needs-me list, to a gitignored default path.

## Acceptance

- [x] Default path is gitignored
- [x] Page passes `docs/kit/render-check.sh` / `check-links.sh` where applicable
- [x] Fixture page contains each row and each needs-me entry

## Log
- s4 · started, tier standard
- s4 · `board.sh --html [<path>]`, default `tmp/board.html` (tmp/ already git-ignored, no .gitignore change). Links (kit, item READMEs, needs-me pointers) are relative to the page's folder. No figures, so render-check does not apply; check-links passes on fixture and real page; real page eyeballed in headless Chrome. test-board 96/0 (B14a–l).
- s4 · done
