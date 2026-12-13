import Mathlib

/-- Every continuous function $f \colon \mathbb{R} \to \mathbb{R}$ is uniformly continuous on $[0, 1]$. -/
theorem unif (f : ℝ → ℝ) (hf : Continuous f) :
    ∀ ε > 0, ∀ x ∈ Set.Icc (0 : ℝ) 1, ∃ δ > 0,
      ∀ y ∈ Set.Icc (0 : ℝ) 1, |x - y| < δ → |f x - f y| < ε := sorry

