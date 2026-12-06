#!/usr/bin/env python3
"""Generate a state-tracking probe fixture.

usage: gen.py <target_tokens> <out_prefix>
Writes <out_prefix>.prompt.txt and <out_prefix>.truth.json.

Task: a change log of config operations on (service, key) variables. 20 TARGET
variables each receive OPS_PER operations (default 10; the pilot used 6) scattered through the log (200
relevant lines); the rest are distractor variables with near-identical names
receiving the same kinds of operation. The model must report each target's
final value. Operations include relative changes, undo, and copy-from-another-
target, so a correct answer needs every relevant line, in order. The target
lines are IDENTICAL at every size (seed 7); only the distractor volume changes.
"""
import json, random, sys

TARGET_TOKENS = int(sys.argv[1]); OUT = sys.argv[2]
TOK_PER_LINE = float(sys.argv[3]) if len(sys.argv) > 3 else 17.0
WORDS = ["amber","basalt","cedar","delta","ember","fjord","garnet","harbor","indigo","juniper",
         "kelp","lumen","maple","nimbus","onyx","pebble","quartz","raven","sable","tundra"]
KEYS = ["timeout_ms","max_conn","retry_limit","batch_size","queue_depth","cache_ttl","pool_size","rate_cap"]
import os
N_TARGET, OPS_PER = 20, int(os.environ.get("OPS_PER", "10"))

def var(w, n, k): return f"svc-{w}-{n:02d}.{k}"

rt = random.Random(7)                       # targets: fixed across sizes
targets = []
while len(targets) < N_TARGET:
    v = var(rt.choice(WORDS), rt.randint(1, 30), rt.choice(KEYS))
    if v not in targets: targets.append(v)

def gen_ops(rng, v, n, peers):
    ops = [("set", rng.randint(10, 900))]
    for _ in range(n - 1):
        r = rng.random()
        if r < 0.30: ops.append(("inc", rng.randint(2, 60)))
        elif r < 0.55: ops.append(("dec", rng.randint(2, 9)))
        elif r < 0.65: ops.append(("double", None))
        elif r < 0.78: ops.append(("set", rng.randint(10, 900)))
        elif r < 0.90: ops.append(("undo", None))
        else: ops.append(("copy", rng.choice([p for p in peers if p != v])))
    return ops

# target op stream: fixed relative order (fractional positions 0..1)
tstream = []
for v in targets:
    for i, op in enumerate(gen_ops(rt, v, OPS_PER, targets)):
        # i-th op of a variable falls in the i-th sixth of the log, jittered
        tstream.append(((i + rt.random()) / OPS_PER, v, op))
tstream.sort()

n_lines = int(TARGET_TOKENS / TOK_PER_LINE)
n_dis = n_lines - len(tstream)
rd = random.Random(1000 + TARGET_TOKENS)    # distractors: per size
# distractor variables: siblings of targets (same service other key, same word/key other number) + random
dvars = set()
for v in targets:
    svc, k = v.split("."); _, w, n = svc.split("-")
    for k2 in KEYS:
        if k2 != k: dvars.add(f"{svc}.{k2}")
    for d in (1, 10, -1):
        n2 = (int(n) + d - 1) % 30 + 1
        dvars.add(var(w, n2, k))
while len(dvars) < max(300, n_dis // 6):
    dvars.add(var(rd.choice(WORDS), rd.randint(1, 30), rd.choice(KEYS)))
dvars = sorted(dvars - set(targets))
dstream = []
started = set()
for _ in range(n_dis):
    v = rd.choice(dvars)
    if v not in started:
        started.add(v); op = ("set", rd.randint(10, 900))
    else:
        op = gen_ops(rd, v, 2, dvars)[1]
        if op[0] == "copy": op = ("copy", rd.choice(dvars + targets))  # distractors may READ targets, never write them
    dstream.append((v, op))

# merge: place target ops at their fractional positions
slots = sorted(int(p * n_lines) for p, _, _ in tstream)
lines, ti, di = [], 0, 0
pos = {s: i for i, s in enumerate(slots)}
tpos = {}
for i, (p, v, op) in enumerate(tstream): tpos.setdefault(int(p * n_lines), []).append((v, op))
seq = []
for ln in range(n_lines + 1):
    for item in tpos.get(ln, []): seq.append(item)
    if di < len(dstream): seq.append(dstream[di]); di += 1

def fmt(i, v, op):
    k, a = op
    body = {"set": f"set to {a}", "inc": f"increase by {a}", "dec": f"decrease by {a}",
            "double": "double the current value", "undo": "undo the most recent change to this variable",
            "copy": f"set to the current value of {a}"}[k]
    return f"[#{i:05d}] {v}: {body}"

# simulate everything (targets may copy targets; distractors never write targets)
val, hist = {}, {}
out = []
for i, (v, op) in enumerate(seq, 1):
    k, a = op
    cur = val.get(v, 0)
    if k == "undo":
        if hist.get(v): val[v] = hist[v].pop()
    else:
        hist.setdefault(v, []).append(cur)
        val[v] = {"set": lambda: a, "inc": lambda: cur + a, "dec": lambda: cur - a,
                  "double": lambda: cur * 2, "copy": lambda: val.get(a, 0)}[k]()
    out.append(fmt(i, v, op))

RULES = """Rules: every variable starts at 0. Entries apply strictly in order of entry number.
"undo the most recent change to this variable" restores the value the variable had before its most recent not-yet-undone change (repeated undos step further back; an undo with nothing to undo does nothing).
"set to the current value of X" copies X's value at that moment."""
q = "\n".join(f"- {v}" for v in targets)
prompt = f"""Below is a configuration change log. After the log you will be asked for the FINAL value of {N_TARGET} specific variables. Work from the log text only; do not write or run code.

{RULES}

<log>
{chr(10).join(out)}
</log>

{RULES}

Report the final value of each of these {N_TARGET} variables after the whole log is applied:
{q}

Reason as needed, then end your answer with one line per variable in exactly this form, inside <answer></answer> tags:
variable = integer
"""
open(OUT + ".prompt.txt", "w").write(prompt)
json.dump({"targets": {v: val[v] for v in targets}, "lines": len(out), "target_lines": len(tstream)},
          open(OUT + ".truth.json", "w"), indent=1)
print(OUT, "lines", len(out), "chars", len(prompt))
