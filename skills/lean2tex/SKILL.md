---
name: lean2tex
description: Turn Lean 4 theorem statements into LaTeX that Lean has checked says exactly the same thing, list what a reader must still judge (names with Mathlib's descriptions, conversions, junk values, a probe for statements that are true for free), compare a Lean theorem with the theorem someone meant, turn LaTeX into Lean, or check LaTeX against a theorem. Use when writing up, explaining or reviewing Lean/Mathlib statements, checking an AI's formal statement, or formalizing a statement given in LaTeX.
---

# lean2tex

`lean2tex` prints a Lean theorem's statement as LaTeX by fixed rules, reads the LaTeX
back with a separate fixed reader, and asks Lean whether the read-back is the same
statement. Only results with `"verified": true` are Lean-checked: known to say exactly the Lean statement.

Run it from inside a Lean project that requires lean2tex (see below). Commands print JSON.

## Lean → LaTeX
    lean2tex path/File.lean                      # every theorem in the file
    lean2tex path/File.lean --name my_thm        # one theorem
    lean2tex --module Mathlib --name Nat.Prime.two_le   # any built module
    lean2tex path/File.lean --format tex         # name<TAB>latex, verified ones only

## LaTeX → Lean
    lean2tex read '\text{For every } x \in \mathbb{R}\text{ we have } \bigl(\text{if } 0 \le x\text{, then } \sqrt{x}^{2} = x\bigr)'

## Check LaTeX against a theorem
    lean2tex check path/File.lean --name my_thm --latex '…'

## Compare a theorem with the theorem someone meant
    lean2tex compare path/File.lean --name my_thm --latex 'THE THEOREM MEANT, as a paper form'
`result`: `same` (definitionally), `same_by_logic` (proved equivalent by logic rules only),
`weaker` (the meant one implies the file's, not back: the file's says less), `stronger`,
`different` (no link by logic alone), `unreadable`. Only logic is used, so `different` can
also mean "equivalent only by mathematics": then compare part by part. Start from the file's
own `latex` and edit it; that keeps it in the reader's grammar.

## Rules for you, the agent
- Use `latex` only when `verified` is true. If it is false, say so; do not repair the
  LaTeX by hand and present it as checked. Use `check` on any LaTeX you write yourself.
- `not_declared`: variables the statement uses that the file never declares; Lean added them by
  itself and guessed their type. Tell the reader: it is right only if the file really has no
  `variable` line for them. If you copied only part of a file, copy its `variable` lines too.
- `words_to_check`: Lean names kept as `\mathtt{…}` (e.g. `\mathtt{Nat{.}Prime}`).
  Lean cannot check what a word means in English; if you gloss one in prose, say it is
  your gloss.
- `comment`: the theorem's doc comment, usually what it is meant to say. Lean does not check
  it. Compare it with the verified `latex` and say plainly where they differ in meaning.
- `reading_notes`: warnings on statement shapes readers over-read, e.g. "∀ n: conditions ⇒ n = 1"
  says only that 1 is the only possible value, not that 1 satisfies the conditions. Pass them on;
  do not describe such a theorem as "the solutions are …".
- Always pass on `junk_values` and `hidden_conversions` to the reader (e.g. ⌊a/b⌋ on ℕ
  rounds down and a/0 = 0; √x = 0 for x < 0). They cover only symbols the tool writes out:
  a kept name (`sSup`, `dist`, …) can hide one, so check those names yourself.
- `proof`: what the proof rests on (`uses_sorry`, `axioms`, `note`), as `#print axioms` says. It
  is not part of `verified`. Never call a statement proved because its `latex` is verified.
- `verified` means *Lean-checked*: the LaTeX says exactly the Lean statement. It never means the
  statement is the theorem meant. To answer that, use `compare`, and pass on the lists below.
- `names`: each kept Lean name with `mathlib_description` (Mathlib's doc string, unchecked).
- `probe`: `proved_by` (a quick tactic proved the statement by itself: easy, or true for free)
  and `conditions_never_hold_by` (its conditions contradict each other: true for free). Report
  either as a warning. No hit means nothing was found, not that the statement is right.
- `definitions` lists definitions from the same file, unfolded and checked; a
  definition's doc comment is not checked (Lean never reads comments).
- Exit code: 0 all verified, 1 some not verified, 2 Lean or usage error.

## Paper-form conventions (needed to write LaTeX that `read`/`check` accept)
- Sentences: `\text{For every } x \in \mathbb{R}\ \text{there is } y \in \mathbb{R}\text{ such that } P`,
  `\text{if } A\text{ and }B\text{, then } C` (A, B separate assumptions: `A → B → C`; bracket an
  assumption that is itself an "and"), `\text{there are no } p, q \in \mathbb{N}\text{ such that } P`.
  "for every", "there is", "then" reach to the end. A statement inside another is bracketed with
  `\bigl(…\bigr)`. The symbol forms (`\forall x \in T:\ P`, `P,\ Q \Rightarrow R`) are read too.
- On ℕ: `\left\lfloor \frac{a}{b} \right\rfloor` is Lean's `a / b`, `a \mathbin{\dot-} b` is `a - b`. A plain fraction or minus is never ℕ's.
- `\forall \varepsilon > 0` and `[a, b]` are over ℝ unless `\text{ in } T` is written.
- Sequences (functions on ℕ): `\left(…\right)_{n \in \mathbb{N}}`; other functions: `\left(x \in \mathbb{R} \mapsto …\right)`; types: `\forall \text{ type } G`.
- The full symbol table is in `Lean2Tex.lean`, section "The reader".

## Setup (once per project)
Add to `lakefile.toml` (Mathlib versions must match lean2tex's `lean-toolchain`):

    [[require]]
    name = "lean2tex"
    git = "https://github.com/yanghangAI/lean2tex"
    rev = "main"

then `lake update lean2tex && lake build Lean2Tex`, and call the script as
`python3 .lake/packages/lean2tex/scripts/lean2tex …` (or put that folder on PATH).
