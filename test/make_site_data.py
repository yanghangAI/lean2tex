"""Build docs/examples.json for the translator page: each example's source and its
checked results, from `scripts/lean2tex examples/*.lean` (run inside this project).

  python3 test/make_site_data.py
"""
import json, os, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORDER = ["intro", "sq_four", "square_roots", "divisibility", "le_zero", "bounded",
         "no_fraction", "twin_primes", "series", "derivative_zero", "three_statements",
         "fermat", "geometric_sum", "uniform_continuity", "sqrt_two_irrational",
         "wilson", "group_of_order_p_squared", "riemann_hypothesis"]
files = [os.path.join("examples", n + ".lean") for n in ORDER]
missing = {f for f in os.listdir(os.path.join(ROOT, "examples")) if f.endswith(".lean")} - {n + ".lean" for n in ORDER}
if missing:
    sys.exit(f"examples not in ORDER: {missing}")
out = subprocess.run([sys.executable, os.path.join(ROOT, "scripts", "lean2tex"), *files],
                     cwd=ROOT, capture_output=True, text=True)
if out.returncode != 0:
    sys.exit("lean2tex failed or not all verified:\n" + out.stdout[-2000:] + out.stderr[-2000:])
reports = json.loads(out.stdout)
answers = json.load(open(os.path.join(ROOT, "examples", "answers.json")))
data = []
for name, rep in zip(ORDER, reports):
    src = open(os.path.join(ROOT, "examples", name + ".lean")).read()
    for t in rep["theorems"]:
        a = answers.get(t["name"].split(".")[-1])
        if a:
            t["answer"] = {"same": a[0] == "same", "why": a[1]}
    data.append({"name": name, "source": src, "theorems": rep["theorems"]})
with open(os.path.join(ROOT, "docs", "examples.json"), "w") as f:
    json.dump(data, f, ensure_ascii=False, indent=0)
n = sum(len(d["theorems"]) for d in data)
print(f"{len(data)} examples, {n} theorems, all verified")
