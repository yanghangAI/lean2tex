"""The comparison with the theorem you meant, and the probe, on test/Compare.lean (known answers)."""
import json, pathlib, subprocess, sys
root = pathlib.Path(__file__).resolve().parent.parent
cli, f = [sys.executable, str(root / "scripts/lean2tex")], str(root / "test/Compare.lean")


def run(*a):
    p = subprocess.run(cli + list(a) + ["--project", str(root), "--format", "json"],
                       capture_output=True, text=True, timeout=1800)
    return json.loads(p.stdout)


B = r"\text{For every } n \in \mathbb{N}:\ "
cases = [
    ("B", B + r"\text{if } 0 < n\text{ and }n + 1 \mid n^{2} + 1\text{, then } n = 1", "same"),
    ("B", r"\{n \in \mathbb{N} : 0 < n\text{ and }n + 1 \mid n^{2} + 1\} \subseteq \{1\}", "same_by_logic"),
    ("B", B + r"\text{if } \bigl(0 < n \text{ and } n + 1 \mid n^{2} + 1\bigr)\text{, then } n = 1", "same_by_logic"),
    ("B", B + r"\text{if } 0 < n\text{, then } n = 1", "weaker"),
    ("B", B + r"\text{if } 0 < n\text{ and }n + 1 \mid n^{2} + 1\text{ and }n < 5\text{, then } n = 1", "stronger"),
    ("B", B + r"\text{if } 0 < n\text{ and }n + 1 \mid n^{2} + 2\text{, then } n = 1", "different"),
    ("B", B + r"\text{if } 0 < n +", "unreadable"),
    ("twin_primes", r"\mathtt{Set{.}Infinite}(\{p \in \mathbb{N} : \mathtt{Nat{.}Prime}(p)\text{ and }\mathtt{Nat{.}Prime}(p + 2)\})", "different"),
]
for name, latex, want in cases:
    got = run("compare", f, "--name", name, "--latex", latex)["result"]
    assert got == want, (name, latex, want, got)

res = {r["name"]: r for r in run(f)["theorems"]}
assert res["never"]["probe"]["conditions_never_hold_by"], res["never"]["probe"]
assert res["bdd"]["probe"]["proved_by"], res["bdd"]["probe"]
assert not res["B"]["probe"]["proved_by"] and not res["B"]["probe"]["conditions_never_hold_by"]
assert all(r["verified"] for r in res.values())
for n in ("B", "lin", "sqrt_eq"):
    assert r"\subseteq" in res[n]["latex"], (n, res[n]["latex"])
assert r"\right)_{n \in \mathbb{N}}" in res["seq_sum"]["latex"], res["seq_sum"]["latex"]
assert r"\mapsto" in res["real_fn"]["latex"], res["real_fn"]["latex"]
assert res["sqrt_eq"]["latex"].endswith(r"\subseteq \{2, -1\}"), res["sqrt_eq"]["latex"]
print(f"compare: ok ({len(cases)} comparisons, probe on {len(res)} theorems)")
