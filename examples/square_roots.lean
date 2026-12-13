import Mathlib

/-- Every positive real number has a positive square root: for every real $x > 0$ there is $y > 0$ with $y^2 = x$. -/
theorem line_1 : ∀ x : ℝ, 0 < x → ∃ y : ℝ, 0 < y → y ^ 2 = x := sorry

/-- Every positive real number has a positive square root: for every real $x > 0$ there is $y > 0$ with $y^2 = x$. -/
theorem line_2 : ∀ x : ℝ, ∃ y : ℝ, 0 < x → 0 < y ∧ y ^ 2 = x := sorry

