import Mathlib

/-- Every group of order $p^2$, for $p$ prime, is abelian. -/
theorem abelian_of_card_sq (G : Type*) [Group G] [Fintype G] (p : ℕ)
    [Fact p.Prime] (h : Fintype.card G = p ^ 2) (x y : G) :
    x * y = y * x := sorry

