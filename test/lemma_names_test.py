"""The tool names Mathlib lemmas inside tactic strings (logicLemmas, notationTactic, ...).
Lean looks them up only when a check runs, in the user's Mathlib, so the build never sees them.
Mathlib deprecates a name before removing it: this test fails on any name that is unknown or
deprecated here, so it is renamed before a newer Mathlib (e.g. the web editor's) drops it.
Run from the repo root: python3 test/lemma_names_test.py"""
import re, subprocess, sys, os
src = open("Lean2Tex.lean").read()
strings = []
for d in ("logicLemmas", "notationTactic", "logicTactics", "probeTactics", "neverTactics"):
    m = re.search(r"^def " + d + r"\b.*?(?=^\S)", src, re.S | re.M)
    if m: strings += re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(0))
text = " ".join(strings)
names = set()
# logicLemmas is a bare comma list, spliced into "simp only [" ++ logicLemmas ++ "]"
m = re.search(r"^def logicLemmas\b.*?(?=^\S)", src, re.S | re.M)
for n in "".join(re.findall(r'"((?:[^"\\]|\\.)*)"', m.group(0))).split(","):
    names.add(n.strip())
for body in re.findall(r"\[([^\]]*)\]", text):
    names |= {n.strip() for n in body.split(",") if re.fullmatch(r"[A-Za-z_][\w.']*", n.strip())}
names |= set(re.findall(r"\b(?:Iff|Set|Nat|Int)\.[\w.']+", text))
assert len(names) > 30, f"found only {len(names)} names: the parsing is broken"
lean = "import Lean2Tex\nset_option linter.deprecated true\n" + "".join(f"#check @{n}\n" for n in sorted(names))
path = "test/.lemma_names.lean"; open(path, "w").write(lean)
out = subprocess.run(["lake", "env", "lean", path], capture_output=True, text=True)
os.remove(path)
bad = [l for l in (out.stdout + out.stderr).splitlines() if re.search(r"error|deprecated|[Uu]nknown", l)]
if bad:
    print("lemma names: FAIL\n" + "\n".join(bad)); sys.exit(1)
print(f"lemma names: ok ({len(names)} names, none unknown or deprecated)")
