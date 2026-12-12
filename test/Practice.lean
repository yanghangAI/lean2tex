import Mathlib
import Lean2Tex

-- s11_f1_flt.lean
namespace P_s11_f1_flt
theorem flt (x y z n : ℕ) (hn : 2 < n) :
    x ^ n + y ^ n ≠ z ^ n := sorry
end P_s11_f1_flt

-- s11_f2_geom.lean
namespace P_s11_f2_geom
theorem geom (n : ℕ) :
    ∑ i ∈ Finset.range (n + 1), 2 ^ i + 1 = 2 ^ (n + 1) := sorry
end P_s11_f2_geom

-- s11_f3_unif.lean
namespace P_s11_f3_unif
theorem unif (f : ℝ → ℝ) (hf : Continuous f) :
    ∀ ε > 0, ∀ x ∈ Set.Icc (0 : ℝ) 1, ∃ δ > 0,
      ∀ y ∈ Set.Icc (0 : ℝ) 1, |x - y| < δ → |f x - f y| < ε := sorry
end P_s11_f3_unif

-- s11_f4_irr.lean
namespace P_s11_f4_irr
/-- x is irrational -/
def IsIrrational (x : ℝ) : Prop := ∀ n : ℤ, x ≠ (n : ℝ)
theorem sqrt_two_irrational : IsIrrational (Real.sqrt 2) := sorry
end P_s11_f4_irr

-- s11_f5_wilson.lean
namespace P_s11_f5_wilson
open Nat
theorem wilson (n : ℕ) (hn : 1 < n) :
    n.Prime ↔ (n - 1)! % n = n - 1 := sorry
end P_s11_f5_wilson

-- s11_f6_abelian.lean
namespace P_s11_f6_abelian
theorem abelian_of_card_sq (G : Type*) [Group G] [Fintype G] (p : ℕ)
    [Fact p.Prime] (h : Fintype.card G = p ^ 2) (x y : G) :
    x * y = y * x := sorry
end P_s11_f6_abelian

-- s5_p1_div.lean
namespace P_s5_p1_div
theorem div_1 : ∀ n : ℕ, 2 ∣ n → 3 ∣ n → 6 ∣ n := sorry
theorem div_2 : ∀ n : ℕ, (2 ∣ n → 3 ∣ n) → 6 ∣ n := sorry
end P_s5_p1_div

-- s5_p2_sqrt.lean
namespace P_s5_p2_sqrt
theorem line_1 : ∀ x : ℝ, 0 < x → ∃ y : ℝ, 0 < y → y ^ 2 = x := sorry
theorem line_2 : ∀ x : ℝ, ∃ y : ℝ, 0 < x → 0 < y ∧ y ^ 2 = x := sorry
end P_s5_p2_sqrt

-- s5_p3_le.lean
namespace P_s5_p3_le
theorem le_zero (x : ℝ) : ∀ ε > 0, x ≤ ε → x ≤ 0 := sorry
end P_s5_p3_le

-- s5_p4_bdd.lean
namespace P_s5_p4_bdd
theorem bdd (f : ℝ → ℝ) (hf : Continuous f)
    (hp : ∀ x, f (x + 1) = f x) : ∀ x, ∃ M : ℝ, |f x| ≤ M := sorry
end P_s5_p4_bdd

-- s5_p5_sq.lean
namespace P_s5_p5_sq
theorem sq_four (x : ℝ) : 0 ≤ x → x ^ 2 = 4 ↔ x = 2 := sorry
end P_s5_p5_sq

-- s5_p6_frac.lean
namespace P_s5_p6_frac
theorem no_frac : ¬ ∃ p q : ℕ, 0 < q ∧ p ^ 2 = 2 * q ^ 2 := sorry
end P_s5_p6_frac

-- s6_twin.lean
namespace P_s6_twin
/-- p and p + 2 are both prime -/
def TwinPrime (p : ℕ) : Prop := p.Prime ∨ (p + 2).Prime
theorem twin_primes : Set.Infinite {p : ℕ | TwinPrime p} := sorry
end P_s6_twin

-- s7_conv.lean
namespace P_s7_conv
theorem conv : Summable (fun n : ℕ => 1 / n ^ 2) := sorry
end P_s7_conv

-- s8_deriv.lean
namespace P_s8_deriv
theorem const_of_deriv_zero (f : ℝ → ℝ) (h : ∀ x, deriv f x = 0) :
    ∀ x y, f x = f y := sorry
end P_s8_deriv

-- s9_abc.lean
namespace P_s9_abc
theorem A : ∃ n : ℕ, 0 < n ∧ n + 1 ∣ n ^ 2 + 1 := sorry
theorem B : ∀ n : ℕ, 0 < n → n + 1 ∣ n ^ 2 + 1 → n = 1 := sorry
theorem C : {n : ℕ | 0 < n ∧ n + 1 ∣ n ^ 2 + 1} = {1} := sorry
end P_s9_abc

#paper
