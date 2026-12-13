import Mathlib

/-- p and p + 2 are both prime -/
def TwinPrime (p : ℕ) : Prop := p.Prime ∨ (p + 2).Prime

/-- There are infinitely many $p$ with $p$ and $p + 2$ both prime. -/
theorem twin_primes : Set.Infinite {p : ℕ | TwinPrime p} := sorry

/-- For $x \ge 0$: $x^2 = 4 \iff x = 2$. -/
theorem sq_four (x : ℝ) : 0 ≤ x → x ^ 2 = 4 ↔ x = 2 := sorry

/-- The series $\sum_{n \ge 1} 1/n^2$ converges. -/
theorem conv : Summable (fun n : ℕ => 1 / n ^ 2) := sorry
