import Mathlib

/-- The Riemann hypothesis: every zero of $\zeta$ other than the trivial zeros $-2, -4, -6, \dots$ has real part $\frac12$. -/
theorem riemann_hypothesis :
    ∀ s : ℂ, riemannZeta s = 0 → (¬∃ n : ℕ, s = -2 * (n + 1)) → s ≠ 1 → s.re = 1 / 2 := sorry

/-- The Riemann hypothesis, as Mathlib states it. -/
theorem riemann_hypothesis' : RiemannHypothesis := sorry
