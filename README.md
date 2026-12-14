# lean2tex

**Is this Lean statement the theorem you meant?**

lean2tex is for a mathematician who has a Lean statement (for example, one written by an AI) and
must decide whether it says the theorem they meant. For each theorem in a Lean file, `#paper` shows:

1. **What the Lean says**, as typeset maths (its *paper form*). It is shown only after Lean checked
   that the maths says exactly the Lean statement, so it carries no mark: only a failure does.
   Anything Lean cannot check is marked ✗ ("read this one in Lean") and never shown as maths. Checked is not "right": it is a
   translation you can trust, of a statement you still have to judge.
2. **A short list of what only you can check**: variables the file never declares (Lean adds them
   by itself and guesses their type: right if the file has no `variable` line for them, otherwise a
   line was not copied), what each kept Lean name means (the first sentence of Mathlib's
   description), numbers in ℕ or ℤ, hidden conversions, junk values, shapes readers
   over-read, and a quick probe in which Lean tries to prove the statement by itself or to show its
   conditions can never hold, a sign it is true for free. Nothing is listed that says "none".
3. **A comparison with the theorem you meant** (step 7, optional): give the theorem you meant as
   LaTeX, and Lean says whether the two are the same, the same up to logic, or which one says more.
   It is in Lean (`#paper_compare`) and the command-line tool, not on the web page: reading is enough
   to judge, and nobody has to type anything.
4. **What the proof rests on**, as `#print axioms` says (separate from the check of the maths).

A comment above a theorem is not shown: nobody can tell from it what was meant.

No AI is involved: every answer comes from Lean, and you do not have to trust the code that
writes the maths.

**Try it without installing anything:** <https://yanghangai.github.io/lean2tex/>. Pick an example,
or paste your file: it runs in the free [Lean web editor](https://live.lean-lang.org), shown on
the page, with lean2tex loaded. Each theorem shows what it says (its paper form, checked by Lean) and a short yellow list of
what only you can check: the Lean names it keeps, whole-number types, junk values, and the quick
probe.

**For coding agents:** a command-line tool with JSON output: the same results, LaTeX → Lean, a
check for LaTeX an agent writes, and the comparison. See [For coding agents](#for-coding-agents).

```lean
/-- p and p + 2 are both prime -/
def TwinPrime (p : ℕ) : Prop := p.Prime ∨ (p + 2).Prime
/-- There are infinitely many p with p and p + 2 both prime. -/
theorem twin_primes : Set.Infinite {p : ℕ | TwinPrime p} := sorry

#paper
```

shows (abridged)

> ### twin_primes
>
> **Says**
> $$\texttt{Set.Infinite}(\{p \in \mathbb{N} : \texttt{TwinPrime}(p)\})$$
> **where**
> $$\texttt{TwinPrime}(p) \;:\Longleftrightarrow\; \texttt{Nat.Prime}(p) \text{ or } \texttt{Nat.Prime}(p + 2) \qquad (p \in \mathbb{N})$$
>
> **⚠ Same theorem? Only you can tell. Check:**
> - `Set.Infinite`: A set is infinite if it is not finite.
> - `Nat.Prime`: `Nat.Prime p` means that `p` is a prime number, that is, a natural number at least 2 whose only divisors are `p` and `1`.
> - In ℕ (natural numbers: no negatives, no fractions): p + 2.
> - Quick probe: found no free proof (not a pass).
> - Compare: copy this line to the end of the file and edit the LaTeX into the theorem you meant. … `#paper_compare twin_primes r#"…"#`
>
> Proof: uses `sorry`, not proved.

The definition says *or*, not *and*. Writing the theorem you meant,

```lean
#paper_compare twin_primes r#"\mathtt{Set{.}Infinite}(\{p \in \mathbb{N} : \mathtt{Nat{.}Prime}(p)\text{ and }\mathtt{Nat{.}Prime}(p + 2)\})"#
```

gives "✗ Lean could not show they are the same by logic alone." On the video's practice file
`bdd` (∀ x, ∃ M, |f x| ≤ M), the probe says "Lean proved this statement by itself, with `aesop`":
M may depend on x, so the statement says nothing about bounded.

## Comparing with the theorem you meant

`#paper_compare name r#"latex"#` reads your paper form with the same fixed reader, and Lean compares
it with `name`'s statement:

| Answer | Meaning |
|---|---|
| ✓ the same | definitionally the same statement |
| ✓ the same, up to logic | proved equivalent by rules of logic and notation only (`tauto`, `simp only` with logic lemmas such as `and_imp`, `Set.mem_setOf_eq`): no mathematics |
| ✗ weaker | yours implies the file's by logic alone, not back: a proof of it is not a proof of yours |
| stronger | the file's implies yours by logic alone: if it is proved, so is yours |
| ✗ different | Lean found no link by logic alone: find where they differ |

Only logic is used on purpose: two true theorems are always "equivalent" as propositions, so a
comparison that used mathematics could call any two true statements the same. Two statements that
differ only by mathematics come out as *different*; read those part by part.

## The quick probe

For each theorem Lean tries, with a small time budget, `decide`, `norm_num`, `simp`, `omega`,
`positivity` and `aesop` on the statement, and the same kind of tactics on its conditions alone to
derive a contradiction. A hit is a fact Lean proved: the statement is easy, or true for free. No hit
means nothing was found, never that the statement is right.

## Why you can trust the maths

1. **The printer** writes the paper form by fixed rules. It is not trusted.
2. **The reader**, separate code, turns the paper form back into Lean one symbol at a time, by
   the fixed table at "The reader" in [`Lean2Tex.lean`](Lean2Tex.lean). It never guesses:
   anything outside its grammar is an error.
3. **Lean** checks that what the reader read is the *same statement* as the one in the file (definitionally
   equal). A definition from your file is checked the same way: its unfolded body must equal
   the definition by `rfl`.

If the printer makes a mistake, the read-back is a different statement, and you see ✗: a printer
mistake is never shown as maths. What you trust is Lean, and the reader, which follows a short, fixed table
of symbols. The reader's code is tested ([`test/Planted.lean`](test/Planted.lean)) but not proved
to follow its table: a mistake in the reader that matched one in the printer could pass.
[`Lean2Tex/Facts.lean`](Lean2Tex/Facts.lean) proves what each symbol means, junk values included.
For example, ⌊a/b⌋ on ℕ is the floor of the real quotient, and √x is 0 for x < 0.

Where Lean's own symbol can mean something a paper would not, the reader maps the paper symbol
to an operation that only accepts the types where the paper meaning holds. A plain minus is never
ℕ's subtraction (which stops at 0), and a fraction is never ℕ's division (which rounds down). So
a paper form that hides one of these traps cannot pass.

[`test/Planted.lean`](test/Planted.lean) takes paper forms that pass and plants 25 plausible
printer mistakes in them, in both the sentence form and the symbol form: a quantifier order swapped,
a bracket moved, ℕ division printed as a fraction, *or* printed as *and*, and so on. The file compiles only if the check refuses every one.

## What it translates, and what it leaves to you

| | |
|---|---|
| **Translated, then checked** | ∀, ∃ and how far each reaches; ⇒, and, or, not, ⇔; variables and their types; numbers; + − · ^; = < ≤ ∣ ∈ ⊆; ⌊a/b⌋ and a ∸ b on ℕ; √, \|x\|, log, exp, π, n!, f′(x), sums over ranges, intervals, sets; definitions from the same file (unfolded) |
| **Kept as Lean names** | Every other name, such as `Continuous`, `Summable` or `Nat.Prime`, shown with the first sentence of Mathlib's own description (its doc string, not checked by Lean) and, on the page, a link to its Mathlib page. The JSON also has its Lean definition when that is one short line. What it means is for you to judge. |
| **The types** | Numbers computed in ℕ or ℤ (*in ℕ: ⌊1/n²⌋*), not only where Lean converts one: a statement that never leaves ℕ is often the trap. (The JSON lists every type.) |
| **Listed for you** | Hidden number conversions, and the junk value of every symbol it writes out (x/0 = 0, 2 − 5 = 0 on ℕ, √x = 0 for x < 0, f′(x) = 0 where f is not differentiable, …). Whether one matters is your call: put the value in and see. A name it keeps can hide a junk value or a convention it never lists (`sSup` of an unbounded set of reals is 0; `dist` on ℝ × ℝ is the max distance). |
| **Said for you, not checked** | What the proof rests on: `sorry`, Lean's standard axioms, or others, as `#print axioms` says. This is separate from the check of the maths. |

### How to read a paper form

- It is written in sentences, as a mathematician writes a statement: *for every x ∈ ℝ we have …*,
  *there is y ∈ ℝ such that …*, *if A and B, then C*, *there are no p, q ∈ ℕ such that …*.
- *For every*, *there is* and *then* reach to the end of the sentence. When an *if … then* or a
  *⟺* follows *for every … we have* or *there is … such that*, it is in brackets, to show that:
  *for every ε > 0 in ℝ we have (if x ≤ ε, then x ≤ 0)*. Every variable's type is
  written: *for every ε > 0 in ℝ*, *for every n ∈ ℕ*. Only *[a, b]* is read as a real interval.
- A statement of the form "if x satisfies these conditions, then x is one of these values" is
  written as the set inclusion it is, *{x ∈ ℝ : conditions} ⊆ {2, −1}*: every solution is among
  the values, and not each value need be a solution. It does not read as an answer, and it looks
  different from *= {2, −1}*. Lean proves the two forms are the same statement.
- A function on ℕ is written as a sequence, *(1/n²)ₙ∈ℕ*; other functions as *x ∈ ℝ ↦ x²*.
- In *if A and B, then C*, A and B are separate assumptions (Lean's `A → B → C`); an assumption
  that is itself an "and" is bracketed.
- A statement inside another one gets brackets, so nothing is left to guess.
- On ℕ, ⌊a/b⌋ is Lean's `a / b`, and a ∸ b is Lean's `a - b`.

## Use it on your own machine

Add it to a Lean project that uses Mathlib:

```toml
[[require]]
name = "lean2tex"
git = "https://github.com/yanghangAI/lean2tex"
rev = "main"
```

then `import Lean2Tex` and write `#paper` (every theorem in the file) or `#paper name`. In Lean's
message pane (the infoview, as in the web editor) the paper form is typeset. On the command line
(`lake env lean File.lean`) it is plain text with the LaTeX.

lean2tex is tested with Lean `v4.37.0-rc2` and Mathlib at the same tag. The
[web editor](https://live.lean-lang.org) runs the newest Mathlib, and a Mathlib rename can break
it there until it is updated: please open an issue if it does.

## For coding agents

`scripts/lean2tex` runs the same print, read back and check from the command line and prints JSON,
so an agent (Claude Code, Codex, Cursor, …) can use LaTeX statements it knows are Lean-checked. Inside a
project that requires lean2tex (above), after `lake build Lean2Tex`:

```sh
L2T=.lake/packages/lean2tex/scripts/lean2tex

python3 $L2T File.lean                         # Lean → LaTeX, every theorem in the file
python3 $L2T File.lean --name my_thm --format tex
python3 $L2T --module Mathlib --name Nat.Prime.two_le
python3 $L2T read '\text{For every } x \in \mathbb{R}\text{ we have } \bigl(\text{if } 0 \le x\text{, then } \sqrt{x}^{2} = x\bigr)'
                                               # LaTeX → Lean: ∀ (x : ℝ), 0 ≤ x → √x ^ 2 = x
python3 $L2T check File.lean --name my_thm --latex '…'
                                               # does this LaTeX say exactly my_thm?
python3 $L2T compare File.lean --name my_thm --latex '…'
                                               # the theorem you meant vs my_thm: same /
                                               # same_by_logic / weaker / stronger / different
```

Each theorem comes back as

```json
{"name": "sq_four", "lean": "sq_four (x : ℝ) : 0 ≤ x → x ^ 2 = 4 ↔ x = 2",
 "latex": "\\text{For every } x \\in \\mathbb{R}\\text{ we have } \\bigl(\\bigl(\\text{if } 0 \\le x\\text{, then } x^{2} = 4\\bigr) \\iff x = 2\\bigr)",
 "verified": true, "why_not_verified": null, "lean_read_back": "…", "definitions": [],
 "words_to_check": [], "not_declared": [], "hidden_conversions": [], "junk_values": [], "not_translated": [],
 "reading_notes": [], "comment": "For $x \\ge 0$: $x^2 = 4 \\iff x = 2$.",
 "names": [], "probe": {"proved_by": null, "conditions_never_hold_by": null, "notes": ["…"]},
 "compare_line": "#paper_compare sq_four r#\"…\"#", "proof": {"uses_sorry": true, "axioms": ["sorryAx"], "note": "…"}}
```

Exit code 0 means all verified, 1 some not verified, 2 a Lean or usage error.

To teach an agent to use it, give it [`skills/lean2tex/SKILL.md`](skills/lean2tex/SKILL.md): it is a
Claude Code skill (copy the folder to `~/.claude/skills/` or your project's `.claude/skills/`) and plain
instructions for any other agent (point your `AGENTS.md` at it). The main rule it gives the agent:
use `latex` only when `verified` is true, and run `check` on any LaTeX it writes itself.

The same JSON is available inside Lean: `#paper_json`, `#paper_check_json name "latex"`,
`#paper_read_json "latex"`, `#paper_compare_json name "latex"`.

### Tests

```
lake build
lake env lean test/Practice.lean   # 20 theorems, all ✓ Lean-checked
lake env lean test/Planted.lean    # 25 planted mistakes, all refused (errors otherwise)
python3 test/make_site_data.py     # the 17 example files through the command line, all verified
python3 test/robust_test.py        # statements it can't read back fail alone, as ✗
python3 test/compare_test.py       # 7 comparisons and the probe, with known answers
python3 test/lemma_names_test.py  # every Mathlib name in the tactic strings exists and is not deprecated
```

## Limits

- Some statements can't be read back yet (for example `∑'` and real powers): they get ✗, and the
  other theorems in the file are checked as usual.
- A comment is not shown: nobody can tell from it what was meant, and Lean never reads it.
- Maths shown says exactly the Lean statement, read literally. It cannot stop a reader from reading
  more into it. For shapes readers predictably over-read, a **Read it as written** note is added by
  fixed rules: for example a "possible values" statement is printed as {n : conditions} ⊆ {values},
  which says every solution is among the values, not that each value is a solution.
- lean2tex loads Mathlib. A file that defines a name Mathlib already has (for example its own
  `Set`, as files written for plain Lean do) must put its code in a namespace
  (`namespace MyFile` … `end MyFile`), or Lean reports "has already been declared".
- Paste a Lean file, not a document: for a Verso or Markdown page, paste the Lean code from its
  ```` ```lean ```` blocks. The page says so if it sees such blocks.

- It is new, and tested on a small set of statements. A ✗ or "not translated" means "read this
  one in Lean", never "the statement is wrong".
- It does not check that the theorem is the one you meant. It shows you what the statement says.
- The proof line repeats what `#print axioms` says. For a proof from an AI, also run lake
  comparator, which checks it in a clean setting: a file can fool checks that run inside it.
- Hidden conversions are dropped from the paper form and listed below it. If one changes the
  meaning, the check fails rather than passing.

## Related tools

These also turn Lean into LaTeX or English: [LeanTeX](https://github.com/kmill/LeanTeX) (with
[LeanTeX-mathlib](https://github.com/kmill/LeanTeX-mathlib)), [leaventex](https://github.com/darshi1337/leaventex),
[imprimatur](https://github.com/theorem-press/imprimatur), [readable-lean-project](https://github.com/kusicheng/readable-lean-project),
and Massot and Miller's Informal Lean. lean2tex differs in that every translation is checked by Lean,
and in being built for checking a statement rather than for typesetting a paper.

imprimatur is the closest: it keeps a paper's LaTeX in step with its own Lean development, reads every
formula back in the paper's notation (with a reader proved correct), and reports `sorry` and axioms
per result. If you are writing a paper from your own Lean, use it. lean2tex's proof line borrows its
idea of showing what each proof rests on beside the statement. lean2tex differs where checking
someone else's statement needs it: it runs in the web editor with nothing to install, shows number
conversions instead of hiding them, keeps every Lean name it doesn't translate as a word to check,
and lists junk values and shapes readers over-read.

## License

Apache-2.0, as Lean and Mathlib. `docs/lz-string.min.js` is lz-string (MIT, see `docs/LZ-STRING-LICENSE.txt`).
