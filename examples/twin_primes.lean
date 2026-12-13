import Mathlib

/-- p and p + 2 are both prime -/
def TwinPrime (p : ℕ) : Prop := p.Prime ∨ (p + 2).Prime

/-- There are infinitely many $p$ with $p$ and $p + 2$ both prime. -/
theorem twin_primes : Set.Infinite {p : ℕ | TwinPrime p} := sorry

