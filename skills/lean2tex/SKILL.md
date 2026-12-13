---
name: lean2tex
description: Turn Lean 4 theorem statements into LaTeX that Lean has checked says exactly the same thing, turn LaTeX statements into Lean, or check that a LaTeX statement (yours or a person's) matches a Lean theorem. Use when writing up, explaining or reviewing Lean/Mathlib statements in maths notation, or when formalizing a statement given in LaTeX.
---

# lean2tex

`lean2tex` prints a Lean theorem's statement as LaTeX by fixed rules, reads the LaTeX
back with a separate fixed reader, and asks Lean whether the read-back is the same
statement. Only results with `"verified": true` are known to be faithful.

Run it from inside a Lean project that requires lean2tex (see below). Commands print JSON.

## Lean → LaTeX
    lean2tex path/File.lean                      # every theorem in the file
    lean2tex path/File.lean --name my_thm        # one theorem
    lean2tex --module Mathlib --name Nat.Prime.two_le   # any built module
    lean2tex path/File.lean --format tex         # name<TAB>latex, verified ones only

## LaTeX → Lean
    lean2tex read '\text{For every } x \in \mathbb{R}:\ \text{if } 0 \le x\text{, then } \sqrt{x}^{2} = x'

## Check LaTeX against a theorem
    lean2tex check path/File.lean --name my_thm --latex '…'

## Rules for you, the agent
- Use `latex` only when `verified` is true. If it is false, say so; do not repair the
  LaTeX by hand and present it as checked. Use `check` on any LaTeX you write yourself.
- `words_to_check`: Lean names kept as `\mathtt{…}` (e.g. `\mathtt{Nat{.}Prime}`).
  Lean cannot check what a word means in English; if you gloss one in prose, say it is
  your gloss.
- `comment`: the theorem's doc comment, usually what it is meant to say. Lean does not check
  it. Compare it with the verified `latex` and say plainly where they differ in meaning.
- `reading_notes`: warnings on statement shapes readers over-read, e.g. "∀ n: conditions ⇒ n = 1"
  says only that 1 is the only possible value, not that 1 satisfies the conditions. Pass them on;
  do not describe such a theorem as "the solutions are …".
- Always pass on `junk_values` and `hidden_conversions` to the reader (e.g. ⌊a/b⌋ on ℕ
  rounds down and a/0 = 0; √x = 0 for x < 0).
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
- Functions: `\left(n \in \mathbb{N} \mapsto …\right)`; types: `\forall \text{ type } G`.
- The full symbol table is in `Lean2Tex.lean`, section "The reader".

## Setup (once per project)
Add to `lakefile.toml` (Mathlib versions must match lean2tex's `lean-toolchain`):

    [[require]]
    name = "lean2tex"
    git = "https://github.com/yanghangAI/lean2tex"
    rev = "main"

then `lake update lean2tex && lake build Lean2Tex`, and call the script as
`python3 .lake/packages/lean2tex/scripts/lean2tex …` (or put that folder on PATH).
