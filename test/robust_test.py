"""Run the CLI on test/Robust.lean: the two hard statements are ✗, the others are ✓, no Lean errors."""
import json, pathlib, subprocess, sys
root = pathlib.Path(__file__).resolve().parent.parent
p = subprocess.run([sys.executable, str(root / "scripts/lean2tex"), str(root / "test/Robust.lean"),
                    "--project", str(root), "--format", "json"], capture_output=True, text=True, timeout=1800)
data = json.loads(p.stdout)
res = {r["name"]: r for r in data["theorems"]}
assert not data["errors"], data["errors"]
assert not res["robust_tsum"]["verified"] and not res["robust_rpow"]["verified"], res
assert res["robust_after"]["verified"], res["robust_after"]
u = res["robust_undeclared"]
assert u["verified"] and len(u["not_declared"]) == 1 and "x \\in \\mathbb{N}" in u["not_declared"][0], u
assert len(res["robust_bound_on_var"]["not_declared"]) == 1, res["robust_bound_on_var"]["not_declared"]
for k in ("robust_declared", "robust_own", "robust_after", "robust_implicit_forall", "robust_multiline_var"):
    assert res[k]["not_declared"] == [], (k, res[k]["not_declared"])
assert [n for n in res["Cantor.robust_cantor"]["not_declared"]] , "Cantor's S, α, β are never declared"
c = res["Cantor.robust_cantor"]
assert c["verified"] and c["definitions"][0]["verified"] and not c["not_translated"], c
assert "\\alpha\\text{ a type}" in c["definitions"][0]["latex"], c["definitions"][0]["latex"]
for k in ("robust_neg_mul", "robust_neg_of_mul"):
    assert res[k]["verified"], (k, res[k]["latex"], res[k]["why_not_verified"])
assert "LEAN ERROR" not in p.stdout + p.stderr, p.stdout + p.stderr
print("robust: ok")
