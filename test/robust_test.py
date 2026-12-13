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
c = res["Cantor.robust_cantor"]
assert c["verified"] and c["definitions"][0]["verified"] and not c["not_translated"], c
assert "\\alpha\\text{ a type}" in c["definitions"][0]["latex"], c["definitions"][0]["latex"]
assert "LEAN ERROR" not in p.stdout + p.stderr, p.stdout + p.stderr
print("robust: ok")
