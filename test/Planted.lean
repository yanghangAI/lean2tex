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

/-! ## Planted bugs

Each line below takes a paper form that passes and plants one plausible printer bug in it.
The file compiles only if the check refuses every one. -/

-- a relation changed
#paper_rejects P_s11_f1_flt.flt "\\forall x, y, z, n \\in \\mathbb{N}:\\ 2 \\le n \\Rightarrow x^{n} + y^{n} \\neq z^{n}"

-- brackets of an arrow lost (div_2 printed as div_1)
#paper_rejects P_s5_p1_div.div_2 "\\forall n \\in \\mathbb{N}:\\ 2 \\mid n,\\ 3 \\mid n \\Rightarrow 6 \\mid n"

-- arrow inside ∃ printed as and
#paper_rejects P_s5_p2_sqrt.line_1 "\\forall x \\in \\mathbb{R}:\\ 0 < x \\Rightarrow \\exists y \\in \\mathbb{R}:\\ 0 < y\\text{ and }y^{2} = x"

-- reach of ⇒ and ⇔ swapped
#paper_rejects P_s5_p5_sq.sq_four "\\forall x \\in \\mathbb{R}:\\ 0 \\le x \\Rightarrow \\bigl(x^{2} = 4 \\iff x = 2\\bigr)"

-- ∀ and ∃ swapped
#paper_rejects P_s5_p4_bdd.bdd "\\forall f \\colon \\mathbb{R} \\to \\mathbb{R}:\\ \\mathtt{Continuous}(f),\\ \\bigl(\\forall x \\in \\mathbb{R}:\\ f(x + 1) = f(x)\\bigr) \\Rightarrow \\exists M \\in \\mathbb{R}\\ \\forall x \\in \\mathbb{R}:\\ \\lvert f(x) \\rvert \\le M"

-- ℕ division printed as a fraction
#paper_rejects P_s7_conv.conv "\\mathtt{Summable}(\\left(n \\in \\mathbb{N} \\mapsto \\frac{1}{n^{2}}\\right))"

-- ℕ subtraction printed as a plain minus
#paper_rejects P_s11_f5_wilson.wilson "\\forall n \\in \\mathbb{N}:\\ 1 < n \\Rightarrow \\bigl(\\mathtt{Nat.Prime}(n) \\iff \\left(n - 1\\right)! \\bmod n = n \\mathbin{\\dot-} 1\\bigr)"

-- or printed as and (in a definition)
#paper_rejects_where P_s6_twin.twin_primes "\\mathtt{Nat.Prime}(p)\\text{ and }\\mathtt{Nat.Prime}(p + 2)"

-- reach of not changed
#paper_rejects P_s5_p6_frac.no_frac "\\exists p, q \\in \\mathbb{N}:\\ \\neg \\bigl(0 < q\\text{ and }p^{2} = 2 q^{2}\\bigr)"

-- ≤ printed as <
#paper_rejects P_s5_p3_le.le_zero "\\forall x \\in \\mathbb{R}\\ \\forall \\varepsilon > 0:\\ x \\le \\varepsilon \\Rightarrow x < 0"

-- order of quantifiers changed
#paper_rejects P_s11_f3_unif.unif "\\forall f \\colon \\mathbb{R} \\to \\mathbb{R}:\\ \\mathtt{Continuous}(f) \\Rightarrow \\forall \\varepsilon > 0\\ \\exists \\delta > 0\\ \\forall x \\in [0, 1]\\ \\forall y \\in [0, 1]:\\ \\bigl(\\lvert x - y \\rvert < \\delta \\Rightarrow \\lvert f(x) - f(y) \\rvert < \\varepsilon\\bigr)"

-- reach of the sum changed
#paper_rejects P_s11_f2_geom.geom "\\forall n \\in \\mathbb{N}:\\ \\sum_{i=0}^{n} \\left(2^{i} + 1\\right) = 2^{n + 1}"

-- range of the sum off by one
#paper_rejects P_s11_f2_geom.geom "\\forall n \\in \\mathbb{N}:\\ \\left(\\sum_{i=0}^{n - 1} 2^{i}\\right) + 1 = 2^{n + 1}"

-- a Lean name dropped
#paper_rejects P_s11_f6_abelian.abelian_of_card_sq "\\forall \\text{ type } G:\\ \\mathtt{Group}(G),\\ \\mathtt{Fintype}(G) \\Rightarrow \\forall p \\in \\mathbb{N}:\\ \\mathtt{Nat.Prime}(p),\\ \\mathtt{Fintype.card}(G) = p^{2} \\Rightarrow \\forall x, y \\in G:\\ x \\cdot y = y \\cdot x"

-- type of a variable changed (in a definition)
#paper_rejects_where P_s11_f4_irr.sqrt_two_irrational "\\forall n \\in \\mathbb{N}:\\ x \\neq n"

-- a set changed
#paper_rejects P_s9_abc.C "\\{n \\in \\mathbb{N} : 0 < n\\text{ and }n + 1 \\mid n^{2} + 1\\} = \\{1, 2\\}"

-- derivative dropped
#paper_rejects P_s8_deriv.const_of_deriv_zero "\\forall f \\colon \\mathbb{R} \\to \\mathbb{R}:\\ \\bigl(\\forall x \\in \\mathbb{R}:\\ f(x) = 0\\bigr) \\Rightarrow \\forall x, y \\in \\mathbb{R}:\\ f(x) = f(y)"

-- ∃ printed as ∀
#paper_rejects P_s9_abc.A "\\forall n \\in \\mathbb{N}:\\ 0 < n\\text{ and }n + 1 \\mid n^{2} + 1"

/-! ### The same kind of mistakes, in the sentence form the printer now writes -/

-- the "then" takes in the ⇔: brackets lost (sq_four)
#paper_rejects P_s5_p5_sq.sq_four "\\text{For every } x \\in \\mathbb{R}:\\ \\text{if } 0 \\le x\\text{, then } x^{2} = 4 \\iff x = 2"

-- the inner "if" flattened into a second assumption (div_2 printed as div_1)
#paper_rejects P_s5_p1_div.div_2 "\\text{For every } n \\in \\mathbb{N}:\\ \\text{if } 2 \\mid n\\text{ and }3 \\mid n\\text{, then } 6 \\mid n"

-- "there is" and "for every" swapped (line_2: y may no longer depend on x)
#paper_rejects P_s5_p2_sqrt.line_2 "\\text{There is } y \\in \\mathbb{R}\\ \\text{for every } x \\in \\mathbb{R}\\text{ such that } \\bigl(\\text{if } 0 < x\\text{, then } \\bigl(0 < y\\text{ and }y^{2} = x\\bigr)\\bigr)"

-- "and" for "or" inside "there are no" (no_frac)
#paper_rejects P_s5_p6_frac.no_frac "\\text{There are no } p, q \\in \\mathbb{N}\\text{ such that } 0 < q\\text{ or }p^{2} = 2 q^{2}"

-- a strict relation made weak in an assumption (B: n = 0 now allowed)
#paper_rejects P_s9_abc.B "\\text{For every } n \\in \\mathbb{N}:\\ \\text{if } 0 \\le n\\text{ and }n + 1 \\mid n^{2} + 1\\text{, then } n = 1"

-- the assumption dropped from "if …, then" (flt)
#paper_rejects P_s11_f1_flt.flt "\\text{For all } x, y, z, n \\in \\mathbb{N}:\\ x^{n} + y^{n} \\neq z^{n}"

-- "there is δ" and "for every y" swapped: δ may now depend on y (unif)
#paper_rejects P_s11_f3_unif.unif "\\text{For every } f \\colon \\mathbb{R} \\to \\mathbb{R}:\\ \\text{if } \\mathtt{Continuous}(f)\\text{, then } \\text{for every } \\varepsilon > 0\\ \\text{for every } x \\in [0, 1]\\ \\text{for every } y \\in [0, 1]\\ \\text{there is } \\delta > 0\\text{ such that } \\bigl(\\text{if } \\lvert x - y \\rvert < \\delta\\text{, then } \\lvert f(x) - f(y) \\rvert < \\varepsilon\\bigr)"
