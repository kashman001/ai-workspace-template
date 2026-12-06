#!/usr/bin/env python3
import json, re, sys
truth = json.load(open(sys.argv[1]))["targets"]
r = json.load(open(sys.argv[2]))
if isinstance(r, list): r = [x for x in r if x.get("type") == "result"][-1]
text = r.get("result", "") or ""
m = re.findall(r"<answer>(.*?)</answer>", text, re.S)
# Score only the final <answer> block; a response without one scores 0, so
# values mentioned in the working never count.
ans = dict(re.findall(r"(svc-[\w-]+\.\w+)\s*=\s*(-?\d+)", m[-1])) if m else {}
ok = sum(1 for v, t in truth.items() if ans.get(v) == str(t))
u = r.get("usage", {})
ctx = u.get("input_tokens", 0) + u.get("cache_read_input_tokens", 0) + u.get("cache_creation_input_tokens", 0)
print(json.dumps({"file": sys.argv[2].split("/")[-1], "correct": ok, "of": len(truth),
                  "input_tokens": ctx, "output_tokens": u.get("output_tokens"),
                  "cost_usd": r.get("total_cost_usd"), "turns": r.get("num_turns"),
                  "models": list((r.get("modelUsage") or {}).keys()), "is_error": r.get("is_error"), "answer_block": bool(m),
                  "wrong": {v: [ans.get(v), t] for v, t in truth.items() if ans.get(v) != str(t)}}))
