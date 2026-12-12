import Mathlib

/-- p and p + 2 are both prime -/
def TwinPrime (p : ℕ) : Prop := p.Prime ∨ (p + 2).Prime
theorem twin_primes : Set.Infinite {p : ℕ | TwinPrime p} := sorry
theorem sq_four (x : ℝ) : 0 ≤ x → x ^ 2 = 4 ↔ x = 2 := sorry
theorem conv : Summable (fun n : ℕ => 1 / n ^ 2) := sorry

#paper
