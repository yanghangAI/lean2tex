# lean2tex

**A Lean statement as textbook maths, with Lean checking the translation.**

`#paper` shows each theorem in a Lean file as typeset maths (its *paper form*), so that a
mathematician who does not read Lean can check what a formal statement says, for example one
written by an AI. No AI is involved, and you do not have to trust the code that writes the maths:
Lean checks every paper form before it is marked ✓.

**Try it without installing anything:** <https://yanghangai.github.io/lean2tex/>, a Lean → LaTeX translator
page. Paste your file; it runs in the free [Lean web editor](https://live.lean-lang.org) with lean2tex loaded.

**For coding agents:** a command-line tool with JSON output, LaTeX → Lean, and a check for LaTeX
written by an agent. See [For coding agents](#for-coding-agents).

```lean
/-- p and p + 2 are both prime -/
def TwinPrime (p : ℕ) : Prop := p.Prime ∨ (p + 2).Prime
theorem twin_primes : Set.Infinite {p : ℕ | TwinPrime p} := sorry
theorem conv : Summable (fun n : ℕ => 1 / n ^ 2) := sorry

#paper
```

shows

> **twin_primes** — ✓ LaTeX checked by Lean: it says exactly the Lean statement
>
> $$\texttt{Set.Infinite}(\{p \in \mathbb{N} : \texttt{TwinPrime}(p)\})$$
>
> where (a definition in this file) — ✓ LaTeX checked by Lean: it says exactly the Lean statement
>
> $$\texttt{TwinPrime}(p) \;:\Longleftrightarrow\; \texttt{Nat.Prime}(p) \text{ or } \texttt{Nat.Prime}(p + 2) \qquad (p \in \mathbb{N})$$
>
> Its comment says “p and p + 2 are both prime”. Lean never reads comments: only the definition counts.
>
> **conv** — ✓ LaTeX checked by Lean: it says exactly the Lean statement
>
> $$\texttt{Summable}\Bigl(n \in \mathbb{N} \mapsto \Bigl\lfloor \frac{1}{n^{2}} \Bigr\rfloor\Bigr)$$
>
> Junk values to think about: division on ℕ rounds down (1/2 = 0), and a/0 = 0.

Both are traps: the definition says *or*, not *and*, and `1 / n ^ 2` divides in ℕ, so almost
every term is 0.

## Why you can trust a ✓

1. **The printer** writes the paper form by fixed rules. It is not trusted.
2. **The reader**, separate code, turns the paper form back into Lean one symbol at a time, by
   the fixed table at "The reader" in [`Lean2Tex.lean`](Lean2Tex.lean). It never guesses:
   anything outside its grammar is an error.
3. **Lean** checks that what the reader read is the *same statement* as yours (definitionally
   equal). A definition from your file is checked the same way: its unfolded body must equal
   the definition by `rfl`.

If the printer makes a mistake, the read-back is a different statement, and you see ✗. You never
get a wrong translation marked ✓. What you trust is Lean, and the reader's table:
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
| **Kept as Lean names** | Every other name, such as `Continuous`, `Summable` or `Nat.Prime`. What Mathlib means by it is for you to check, by hovering it. |
| **Listed for you** | Hidden number conversions, and every operation with a junk value (x/0 = 0, 2 − 5 = 0 on ℕ, √x = 0 for x < 0, f′(x) = 0 where f is not differentiable, …). Whether one matters is your call. |

### How to read a paper form

- It is written in sentences, as a mathematician writes a statement: *for every x ∈ ℝ: …*,
  *there is y ∈ ℝ such that …*, *if A and B, then C*, *there are no p, q ∈ ℕ such that …*.
- *For every*, *there is* and *then* reach to the end of the sentence. *For every ε > 0* and
  *[a, b]* are over ℝ unless another type is written.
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
so an agent (Claude Code, Codex, Cursor, …) can use LaTeX statements it knows are faithful. Inside a
project that requires lean2tex (above), after `lake build Lean2Tex`:

```sh
L2T=.lake/packages/lean2tex/scripts/lean2tex

python3 $L2T File.lean                         # Lean → LaTeX, every theorem in the file
python3 $L2T File.lean --name my_thm --format tex
python3 $L2T --module Mathlib --name Nat.Prime.two_le
python3 $L2T read '\text{For every } x \in \mathbb{R}:\ \text{if } 0 \le x\text{, then } \sqrt{x}^{2} = x'
                                               # LaTeX → Lean: ∀ (x : ℝ), 0 ≤ x → √x ^ 2 = x
python3 $L2T check File.lean --name my_thm --latex '…'
                                               # does this LaTeX say exactly my_thm?
```

Each theorem comes back as

```json
{"name": "sq_four", "lean": "sq_four (x : ℝ) : 0 ≤ x → x ^ 2 = 4 ↔ x = 2",
 "latex": "\\text{For every } x \\in \\mathbb{R}:\\ \\bigl(\\text{if } 0 \\le x\\text{, then } x^{2} = 4\\bigr) \\iff x = 2",
 "verified": true, "why_not_verified": null, "lean_read_back": "…", "definitions": [],
 "words_to_check": [], "hidden_conversions": [], "junk_values": [], "not_translated": [],
 "reading_notes": [], "comment": "For $x \\ge 0$: $x^2 = 4 \\iff x = 2$."}
```

Exit code 0 means all verified, 1 some not verified, 2 a Lean or usage error.

To teach an agent to use it, give it [`skills/lean2tex/SKILL.md`](skills/lean2tex/SKILL.md): it is a
Claude Code skill (copy the folder to `~/.claude/skills/` or your project's `.claude/skills/`) and plain
instructions for any other agent (point your `AGENTS.md` at it). The main rule it gives the agent:
use `latex` only when `verified` is true, and run `check` on any LaTeX it writes itself.

The same JSON is available inside Lean: `#paper_json`, `#paper_check_json name "latex"`,
`#paper_read_json "latex"`.

### Tests

```
lake build
lake env lean test/Practice.lean   # 20 theorems, all ✓
lake env lean test/Planted.lean    # 25 planted mistakes, all refused (errors otherwise)
python3 test/make_site_data.py     # the 17 example files through the command line, all verified
```

## Limits

- A theorem's doc comment is shown as its **original statement**, beside the checked LaTeX, so you
  can compare what it is meant to say with what it says. Lean never reads comments: the comment
  itself is not checked.
- A ✓ says the LaTeX is the same statement as the Lean, read literally. It cannot stop a reader
  from reading more into it. For shapes readers predictably over-read, a **How to read it** note is
  added by fixed rules: for example "∀ n: conditions ⇒ n = 1" says 1 is the only possible value,
  not that 1 satisfies the conditions (√x = −1 ⇒ x = 1 is true, but 1 is not a solution).

- It is new, and tested on a small set of statements. A ✗ or "not translated" means "read this
  one in Lean", never "the statement is wrong".
- It does not check that a proof has no `sorry` or extra axioms (use `#print axioms`), or that
  the theorem is the one you meant. It shows you what the statement says.
- Hidden conversions are dropped from the paper form and listed below it. If one changes the
  meaning, the check fails rather than passing.

## Related tools

These also turn Lean into LaTeX or English: [LeanTeX](https://github.com/kmill/LeanTeX) (with
[LeanTeX-mathlib](https://github.com/kmill/LeanTeX-mathlib)), [leaventex](https://github.com/darshi1337/leaventex),
[imprimatur](https://github.com/theorem-press/imprimatur), [readable-lean-project](https://github.com/kusicheng/readable-lean-project),
and Massot and Miller's Informal Lean. lean2tex differs in that every translation is checked by Lean,
and in being built for checking a statement rather than for typesetting a paper.

## License

Apache-2.0, as Lean and Mathlib. `docs/lz-string.min.js` is lz-string (MIT, see `docs/LZ-STRING-LICENSE.txt`).
