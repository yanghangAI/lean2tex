import Mathlib

/-- A continuous function $f \colon \mathbb{R} \to \mathbb{R}$ with $f(x + 1) = f(x)$ for all $x$ is bounded. -/
theorem bdd (f : ℝ → ℝ) (hf : Continuous f)
    (hp : ∀ x, f (x + 1) = f x) : ∀ x, ∃ M : ℝ, |f x| ≤ M := sorry

