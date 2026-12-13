"""Build docs/examples.html from the real output of test/Practice.lean and test/Planted.lean.

Usage (from the repository root):
    lake env lean test/Practice.lean > practice.txt
    lake env lean test/Planted.lean > planted.txt
    python3 test/make_examples.py practice.txt planted.txt docs/examples.html
"""
import html
import json
import re
import sys

prac, plant, out = sys.argv[1:4]
src = open("test/Practice.lean").read()
answers = json.load(open("examples/answers.json"))

# the source of each practice file, by namespace
sources = {}
for m in re.finditer(r"-- (\S+)\.lean\nnamespace (\S+)\n(.*?)\nend \2", src, re.S):
    sources[m.group(2)] = (m.group(1), m.group(3).strip())


def inline(s):
    s = html.escape(s)
    return re.sub(r"`([^`]*)`", r"<code>\1</code>", s)


# results, from the plain-text form of each message
results = []
cur = None
lines = open(prac).read().splitlines()
for i, line in enumerate(lines):
    m = re.match(r"(P_\S+?)\.(\S+): (✓|✗)(?: Faithful: Lean checked that this LaTeX says exactly the Lean statement\. Not checked: that it is the theorem you meant\.| LaTeX NOT verified)?(.*)", line)
    if m:
        cur = {"ns": m.group(1), "name": m.group(2), "ok": m.group(3) == "✓", "why": m.group(4),
               "paper": "", "defs": [], "notes": [], "comment": ""}
        results.append(cur)
        continue
    if cur is None:
        continue
    if line.startswith("  original statement (its comment): "):
        cur["comment"] = line[len("  original statement (its comment): "):]
    elif line.startswith("  paper form: "):
        cur["paper"] = line[len("  paper form: "):]
    elif line.startswith("  where: "):
        cur["defs"].append((line[len("  where: "):], lines[i + 1].strip()))
    else:
        m = re.match(r"  (name \(step 4\)|conversion \(step 5\)|junk value \(step 6\)|how to read it \(step 7\)|probe \(step 7\)|NOT TRANSLATED|proof \(not part of the ✓\)): (.*)", line)
        if m:
            cur["notes"].append((m.group(1), m.group(2)))

parts = []
seen = set()
for r in results:
    if r["ns"] not in seen:
        seen.add(r["ns"])
        fname, body = sources[r["ns"]]
        parts.append(f"<h2>{html.escape(fname)}.lean</h2><pre>{html.escape(body)}</pre>")
    # the theorem as written in the file
    m = re.search(r"(?:theorem|lemma)\s+" + re.escape(r["name"]) + r"\b(.*?):=", sources[r["ns"]][1], re.S)
    orig = (f"<div class=orig><span class=lbl>Original</span>{inline(r['comment'])}"
            f" <span class=unchk>(its doc comment)</span></div>") if r["comment"] else ""
    ans = answers.get(r["name"])
    verdict = ""
    if ans:
        same = ans[0] == "same"
        verdict = (f"<details class=verdict><summary><b>Original vs Lean:</b> show the answer "
                   f"<span class=unchk>(a person's judgement; Lean cannot check this)</span></summary>"
                   f"<span class={'ok' if same else 'bad'}>{'Same' if same else 'Different'}.</span> {inline(ans[1])}</details>")
    stmt = ("theorem " + r["name"] + " " + " ".join(m.group(1).split())) if m else ""
    mark = ("<span class=ok>✓ faithful: Lean checked this LaTeX says exactly the Lean statement (not that it is the theorem meant)</span>" if r["ok"]
            else f"<span class=bad>✗ not verified{html.escape(r['why'])}</span>")
    parts.append(f"<div class=thm><b>{html.escape(r['name'])}</b>" + orig
                 + (f"<div class=lean><span class=lbl>Lean</span><code>{html.escape(stmt)}</code></div>" if stmt else "")
                 + f"<div class=paper><span class=lbl>LaTeX</span><span class=f>$\\displaystyle {r['paper']}$</span><div class=lmark>{mark}</div></div>"
                 + verdict)
    for status, form in r["defs"]:
        parts.append(f"<div>where (a definition in this file) — {html.escape(status)}</div>"
                     f"<div class=paper><span class=lbl></span><span class=f>$\\displaystyle {form}$</span></div>")
    if r["notes"]:
        parts.append("<ul>" + "".join(f"<li{' class=read' if k.startswith('how to read it') or (k.startswith('probe') and ('Lean proved' in v or 'never all hold' in v)) else ''}><i>{html.escape(k)}</i>: {inline(v)}</li>"
                                      for k, v in r["notes"]) + "</ul>")
    parts.append("</div>")

# planted mistakes: the comment above each #paper_rejects line, and Lean's answer
pl = open("test/Planted.lean").read()
bugs = re.findall(r"-- (.*)\n#paper_rejects(?:_where)? (\S+) ", pl)
answers = [l for l in open(plant).read().splitlines()
           if "refused, as it should be" in l or "ACCEPTED" in l]
rows = []
for (bug, thm), ans in zip(bugs, answers):
    ok = "refused" in ans
    why = ans.split("refused, as it should be: ", 1)[-1] if ok else ans
    rows.append(f"<tr><td>{'✓ refused' if ok else '✗ ACCEPTED'}</td>"
                f"<td><code>{html.escape(thm.split('.')[-1])}</code></td>"
                f"<td>{html.escape(bug)}</td><td>{html.escape(why[:90])}</td></tr>")
nref = sum("refused" in a for a in answers)
nthm_ok = sum(r["ok"] for r in results)
ndef = sum(len(r["defs"]) for r in results)
ndef_ok = sum(1 for r in results for d in r["defs"] if d[0].startswith("✓"))

page = f"""<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>lean2tex examples</title>
<meta name="viewport" content="width=device-width, initial-scale=1">
<link rel="stylesheet" href="https://cdn.jsdelivr.net/npm/katex@0.16.11/dist/katex.min.css">
<script defer src="https://cdn.jsdelivr.net/npm/katex@0.16.11/dist/katex.min.js"></script>
<script defer src="https://cdn.jsdelivr.net/npm/katex@0.16.11/dist/contrib/auto-render.min.js"
 onload="renderMathInElement(document.body,{{delimiters:[{{left:'$$',right:'$$',display:true}},{{left:'$',right:'$',display:false}}]}})"></script>
<style>
body{{font:16px/1.5 system-ui,sans-serif;max-width:960px;margin:2em auto;padding:0 1em;color:#1d1d1f}}
pre{{background:#f2f4f8;padding:.6em;overflow-x:auto;font-size:14px}}
.thm{{border-left:3px solid #4a7;padding-left:1em;margin:1em 0}} .paper{{font-size:17px}}
.orig{{margin:.5em 0 .2em}} .lmark{{font-size:14px}}
details.verdict{{margin:.3em 0 .4em;font-size:15px}} details.verdict summary{{cursor:pointer;color:#1f5fa8}} .unchk{{color:#60646c;font-size:13px}}
.lean{{margin:.5em 0 .2em}} .lean code{{display:inline-block;font-size:14px;padding:.3em .5em;white-space:pre-wrap}}
.lbl{{display:inline-block;min-width:5.6em;font-size:12px;color:#60646c;text-transform:uppercase;letter-spacing:.04em}}
.paper{{display:grid;grid-template-columns:5.6em 1fr;align-items:baseline}} .paper .f{{line-height:2}}
.paper .lmark{{grid-column:2}}
li.read{{background:#fff7e0;padding:.2em .4em;border-radius:4px;list-style:none;margin-left:-1.2em}}
.ok{{color:#070}} .bad{{color:#c00}} code{{background:#f2f2f4;padding:0 .25em}}
td{{border-bottom:1px solid #ddd;padding:.25em .6em;vertical-align:top}}
</style></head><body>
<p><a href="index.html">← lean2tex</a></p>
<h1>Examples</h1>
<p>The real output of <code>#paper</code> on 16 small practice files (<code>test/Practice.lean</code>):
Each theorem has three rows. <b>Original</b> is what it is meant to say (its doc comment, in ordinary maths).
<b>Lean</b> is the statement as written. <b>LaTeX</b> is lean2tex's translation of the Lean, and its ✓ means
Lean checked that the LaTeX says exactly the Lean statement: {nthm_ok} of {len(results)} theorems, and
{ndef_ok} of {ndef} definitions. <b>The ✓ says nothing about the original.</b> Whether the Lean says what
the original says is the reader's job, and many of these files get it wrong on purpose: compare the
Original row with the LaTeX row, decide, then open "Original vs Lean" for the answer.
Names in typewriter type are Lean names, kept as they are: what Mathlib means by them is for you to check.</p>
{''.join(parts)}
<h2>Does the check catch mistakes?</h2>
<p>From <code>test/Planted.lean</code>: each row takes a paper form above that passes, plants one plausible
printer mistake in it, and asks the check again. It must refuse every one: {nref} of {len(bugs)} refused.</p>
<table>{''.join(rows)}</table>
</body></html>"""
open(out, "w").write(page)
print(len(results), "theorems,", nthm_ok, "checked;", nref, "/", len(bugs), "planted refused")
