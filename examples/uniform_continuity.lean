import Mathlib

theorem unif (f : ℝ → ℝ) (hf : Continuous f) :
    ∀ ε > 0, ∀ x ∈ Set.Icc (0 : ℝ) 1, ∃ δ > 0,
      ∀ y ∈ Set.Icc (0 : ℝ) 1, |x - y| < δ → |f x - f y| < ε := sorry

