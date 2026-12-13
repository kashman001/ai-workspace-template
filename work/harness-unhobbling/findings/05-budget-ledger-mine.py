#!/usr/bin/env python3
"""Mine the handoff ledgers for how sessions ended relative to the context budget.

Read-only. Run from the workspace root:
    python3 -I work/harness-unhobbling/findings/05-budget-ledger-mine.py            # summary
    python3 -I work/harness-unhobbling/findings/05-budget-ledger-mine.py --rows     # one TSV row per block
    python3 -I work/harness-unhobbling/findings/05-budget-ledger-mine.py --coded    # tally the hand-coded TSV

Each "# ..." top-level block in work/*/handoff.md and handoff-archive.md is one
session. For each block it extracts:
  end_k    - the token count (in K) the block reports for its rollover/close, if any
  ending   - STOP | WARN | early-roll (rolled over below WARN) | checkpoint | unknown
  outcome  - partial (header or body says the unit was left mid-way) | done | unclear
Thresholds in force are taken from the block date: 120K/150K before 2026-12-06,
160K/200K from then on (context-budget.env history, TADR-0016).
All regexes are heuristics over free text; spot-check with --rows.
"""
import glob
import re
import sys
from collections import Counter, defaultdict

K_NUM = r"(\d{2,3}(?:\.\d)?)\s?K\b"
NEAR = re.compile(
    r"(?:roll\w*|WARN|STOP|checkpoint\w*|closed?|ended|stopp\w*|at)\s[^.\n]{0,40}?~?" + K_NUM
    + r"|~?" + K_NUM + r"[^.\n]{0,25}?(?:WARN|STOP|roll\w*)",
    re.I,
)
STOP_RE = re.compile(r"\bSTOP\b(?:\s(?:rollover|at|boundary|notice|fired|hit|crossed|reached)|\s?\(|\s~?\d)|\bpast STOP\b|\bat STOP\b", re.I)
WARN_RE = re.compile(r"\bWARN\b(?:\s(?:rollover|at|crossing|fired|hit|reached)|\s?\(|\s~?\d)|\bpast WARN\b|\bat WARN\b", re.I)
ROLL_RE = re.compile(r"\broll(?:ed|ing)?[ -]?over\b|\brolled\b|\brollover\b", re.I)
CHECKPOINT_RE = re.compile(r"\bcheckpoint\b", re.I)
PARTIAL_RE = re.compile(
    r"\bmid-(?:way|ticket|task|unit|step|edit|run|implementation|node|fix|pass|wave)\b"
    r"|\bhalf[- ](?:done|finished|built)\b|\bpartial(?:ly)?\b|\bunfinished\b|\bincomplete\b"
    r"|\bin[- ]progress\b|\bWIP\b|\bleft off\b|\bpartway\b|\bnot (?:yet )?(?:finished|committed|complete)\b"
    r"|\buncommitted\b|\bstopped (?:mid|before|partway)",
    re.I,
)
DONE_RE = re.compile(r"\b(?:done|finished|complete[d]?|resolved|merged|landed|shipped|closed)\b", re.I)


def thresholds(date):
    return (160, 200) if date and date >= "2026-12-06" else (120, 150)


def blocks():
    for path in sorted(glob.glob("work/*/handoff.md") + glob.glob("work/*/handoff-archive.md")):
        item = path.split("/")[1]
        text = open(path, encoding="utf-8").read()
        text = re.sub(r"<!--.*?-->", "", text, flags=re.S)
        parts = re.split(r"(?m)^(?=# )", text)
        for p in parts:
            if not p.startswith("# "):
                continue
            header, _, body = p.partition("\n")
            if not re.search(r"handoff|session", header, re.I):
                continue  # file title, not a session block
            yield item, path, header.strip(), body


def classify(header, body):
    whole = header + "\n" + body
    m = re.search(r"\d{4}-\d{2}-\d{2}", header) or re.search(r"\d{4}-\d{2}-\d{2}", body)
    date = m.group(0) if m else ""
    warn, stop = thresholds(date)
    ks = []
    for mm in NEAR.finditer(whole):
        v = mm.group(1) or mm.group(2) or mm.group(3)
        if v:
            f = float(v)
            if 30 <= f <= 400:
                ks.append(f)
    end_k = max(ks) if ks else None
    if STOP_RE.search(whole) or (end_k and end_k >= stop):
        ending = "STOP"
    elif WARN_RE.search(whole) or (end_k and end_k >= warn):
        ending = "WARN"
    elif ROLL_RE.search(whole) and end_k:
        ending = "early-roll"
    elif CHECKPOINT_RE.search(header):
        ending = "checkpoint"
    else:
        ending = "unknown"
    if PARTIAL_RE.search(header):
        outcome = "partial(header)"
    elif PARTIAL_RE.search(body):
        outcome = "partial(body)"
    elif DONE_RE.search(header):
        outcome = "done(header)"
    else:
        outcome = "unclear"
    return date, warn, stop, end_k, ending, outcome


def coded(path="work/harness-unhobbling/findings/05-budget-ledger-coded.tsv"):
    """Tally the hand-coded rollover events (signal x code)."""
    rows = [l.rstrip("\n").split("\t") for l in open(path, encoding="utf-8")
            if not l.startswith("#") and not l.startswith("source")]
    tab = defaultdict(Counter)
    for r in rows:
        tab[r[2]][r[3]] += 1
    codes = ["U", "F", "P", "E", "X", "?"]
    print(f"hand-coded events: {len(rows)}")
    print("signal".ljust(8), *(c.ljust(4) for c in codes), "n")
    for s in ["WARN", "STOP", "none"]:
        print(s.ljust(8), *(str(tab[s][c]).ljust(4) for c in codes), sum(tab[s].values()))
    for s in ["WARN", "STOP"]:
        known = sum(tab[s][c] for c in "UFP")
        if known:
            print(f"{s}: budget-driven events with known unit state = {known}; "
                  f"P (left partly done / tail deferred) = {tab[s]['P']} ({tab[s]['P'] / known:.0%})")
    e = [float(r[1]) for r in rows if r[3] == "E" and r[1] not in ("-", "")]
    if e:
        e.sort()
        print(f"E (rolled with room left): n={len(e)} end_k median={e[len(e)//2]:.0f} min={e[0]:.0f} max={e[-1]:.0f}")


def main():
    if "--coded" in sys.argv:
        coded()
        return
    rows = []
    for item, path, header, body in blocks():
        date, warn, stop, end_k, ending, outcome = classify(header, body)
        rows.append((item, path, date, warn, stop, end_k, ending, outcome, header[:140]))
    if "--rows" in sys.argv:
        print("item\tdate\tthresholds\tend_k\tending\toutcome\theader")
        for r in rows:
            print(f"{r[0]}\t{r[2]}\t{r[3]}/{r[4]}\t{r[5] or ''}\t{r[6]}\t{r[7]}\t{r[8]}")
        return
    print(f"blocks: {len(rows)} from {len({r[1] for r in rows})} files")
    print("era (thresholds) counts:", dict(Counter(f'{r[3]}/{r[4]}' for r in rows)))
    print("with an end token count:", sum(1 for r in rows if r[5]))
    print("\nending x outcome:")
    tab = defaultdict(Counter)
    for r in rows:
        tab[r[6]][r[7]] += 1
    cols = ["partial(header)", "partial(body)", "done(header)", "unclear"]
    print("ending".ljust(12), *(c.ljust(16) for c in cols), "n")
    for e in ["STOP", "WARN", "early-roll", "checkpoint", "unknown"]:
        n = sum(tab[e].values())
        print(e.ljust(12), *(str(tab[e][c]).ljust(16) for c in cols), n)
        if n:
            p = tab[e]["partial(header)"] + tab[e]["partial(body)"]
            print("".ljust(12), f"any-partial share {p}/{n} = {p / n:.0%}; header-partial {tab[e]['partial(header)'] / n:.0%}")
    print("\nend_k distribution by ending (K):")
    for e in ["STOP", "WARN", "early-roll"]:
        v = sorted(r[5] for r in rows if r[6] == e and r[5])
        if v:
            med = v[len(v) // 2]
            print(f"  {e}: n={len(v)} min={v[0]} median={med} max={v[-1]}")
    v = sorted(r[5] - r[3] for r in rows if r[6] == "WARN" and r[5])
    if v:
        print(f"  WARN endings: K past WARN  median={v[len(v)//2]:.0f} ; share that closed within 10K of WARN: "
              f"{sum(1 for x in v if x <= 10)}/{len(v)}")


if __name__ == "__main__":
    main()
