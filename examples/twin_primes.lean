import Mathlib

/-- p and p + 2 are both prime -/
def TwinPrime (p : ℕ) : Prop := p.Prime ∨ (p + 2).Prime

theorem twin_primes : Set.Infinite {p : ℕ | TwinPrime p} := sorry

