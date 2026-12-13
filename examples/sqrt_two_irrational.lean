import Mathlib

/-- x is irrational -/
def IsIrrational (x : ℝ) : Prop := ∀ n : ℤ, x ≠ (n : ℝ)

/-- $\sqrt{2}$ is irrational. -/
theorem sqrt_two_irrational : IsIrrational (Real.sqrt 2) := sorry

