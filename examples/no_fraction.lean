import Mathlib

/-- $\sqrt{2}$ is not a fraction: $\sqrt{2} \ne p/q$ for all $p, q \in \mathbb{N}$ with $q > 0$. -/
theorem no_frac : ¬ ∃ p q : ℕ, 0 < q ∧ p ^ 2 = 2 * q ^ 2 := sorry

