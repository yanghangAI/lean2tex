import Mathlib

/-- $1 + 2 + 4 + \cdots + 2^n = 2^{n+1} - 1$. -/
theorem geom (n : ℕ) :
    ∑ i ∈ Finset.range (n + 1), 2 ^ i + 1 = 2 ^ (n + 1) := sorry

