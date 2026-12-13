import Mathlib

/-- A differentiable function $f \colon \mathbb{R} \to \mathbb{R}$ with $f' = 0$ everywhere is constant. -/
theorem const_of_deriv_zero (f : ℝ → ℝ) (h : ∀ x, deriv f x = 0) :
    ∀ x y, f x = f y := sorry

