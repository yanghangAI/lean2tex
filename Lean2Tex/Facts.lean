import Lean2Tex

/-!
# What each paper symbol means (proved)

The reader in `Lean2Tex.lean` maps each paper symbol to a Lean symbol or to one of
the `Lean2Tex.Paper` operations. This file proves that each one means what the
paper symbol means in a textbook, and names its junk values. It is part of what
you trust: read it once.
-/

namespace Lean2Tex.Paper

/-! ## What the mappings mean (proved) -/

section facts
open Finset

-- `a ∸ b`: the usual difference when b ≤ a, and 0 otherwise
example (a b : ℕ) (h : b ≤ a) : ((nsub a b : ℕ) : ℤ) = (a : ℤ) - b := by simp [nsub, h]
example (a b : ℕ) (h : a ≤ b) : nsub a b = 0 := Nat.sub_eq_zero_of_le h

-- `⌊a/b⌋` on ℕ is the floor of the real quotient (including b = 0: both are 0)
example (a b : ℕ) : ndiv a b = ⌊(a : ℝ) / b⌋₊ := (Nat.floor_div_eq_div a b).symm

-- `a/b`: the real quotient when b ≠ 0; Lean's junk value a/0 = 0
example (a b : ℝ) (hb : b ≠ 0) : div a b * b = a := div_mul_cancel₀ a hb
example (a : ℝ) : div a 0 = 0 := div_zero a

-- `a div b` on ℤ: a = b·(a div b) + (a mod b) with 0 ≤ a mod b < |b|; junk a div 0 = 0
example (a b : ℤ) : b * idiv a b + a % b = a := Int.mul_ediv_add_emod a b
example (a : ℤ) : idiv a 0 = 0 := Int.ediv_zero a

-- `a - b` is the inverse of `+` (in any additive group)
example (a b : ℝ) : sub a b + b = a := sub_add_cancel a b

-- `n mod m`: n = m·⌊n/m⌋ + (n mod m) with n mod m < m when m > 0; junk n mod 0 = n
example (n m : ℕ) : m * (n / m) + n % m = n := Nat.div_add_mod n m
example (n m : ℕ) (h : 0 < m) : n % m < m := Nat.mod_lt n h
example (n : ℕ) : n % 0 = n := Nat.mod_zero n

-- `√x`: the nonnegative square root for x ≥ 0; junk √x = 0 for x < 0
example (x : ℝ) (h : 0 ≤ x) : Real.sqrt x ^ 2 = x ∧ 0 ≤ Real.sqrt x :=
  ⟨Real.sq_sqrt h, Real.sqrt_nonneg x⟩
example (x : ℝ) (h : x < 0) : Real.sqrt x = 0 := Real.sqrt_eq_zero_of_nonpos h.le

-- `|x|`
example (x : ℝ) (h : 0 ≤ x) : |x| = x := abs_of_nonneg h
example (x : ℝ) (h : x < 0) : |x| = -x := abs_of_neg h

-- `log x`: inverse of exp for x > 0; junk log 0 = 0 and log x = log |x|
example (x : ℝ) (h : 0 < x) : Real.exp (Real.log x) = x := Real.exp_log h
example : Real.log 0 = 0 := Real.log_zero
example (x : ℝ) : Real.log |x| = Real.log x := Real.log_abs x

-- `x⁻¹`: x · x⁻¹ = 1 for x ≠ 0; junk 0⁻¹ = 0
example (x : ℝ) (h : x ≠ 0) : x * x⁻¹ = 1 := mul_inv_cancel₀ h
example : (0 : ℝ)⁻¹ = 0 := inv_zero

-- `x^n` (n ∈ ℕ): repeated multiplication
example (x : ℝ) (n : ℕ) : x ^ (n + 1) = x ^ n * x := pow_succ x n
example (x : ℝ) : x ^ (0 : ℕ) = 1 := pow_zero x

-- `n!`
example (n : ℕ) : Nat.factorial (n + 1) = (n + 1) * Nat.factorial n := Nat.factorial_succ n
example : Nat.factorial 0 = 1 := Nat.factorial_zero

-- `∑_{i=0}^{k} f(i)` is a sum over range (k + 1) = {0, …, k}; empty when the range is empty
example (f : ℕ → ℝ) (n : ℕ) :
    ∑ i ∈ range (n + 1), f i = (∑ i ∈ range n, f i) + f n := sum_range_succ f n
example (f : ℕ → ℝ) : ∑ i ∈ range 0, f i = 0 := sum_range_zero f

-- `[a, b]` (reals) and `{x ∈ T : P}`
example (a b x : ℝ) : x ∈ Set.Icc a b ↔ a ≤ x ∧ x ≤ b := Set.mem_Icc
example (P : ℕ → Prop) (n : ℕ) : n ∈ {m : ℕ | P m} ↔ P n := Iff.rfl

-- `f'(x)`: the derivative where f is differentiable; junk f'(x) = 0 where it is not
example (f : ℝ → ℝ) (x a : ℝ) (h : HasDerivAt f a x) : deriv f x = a := h.deriv
example (f : ℝ → ℝ) (x : ℝ) (h : ¬ DifferentiableAt ℝ f x) : deriv f x = 0 :=
  deriv_zero_of_not_differentiableAt h

end facts

end Lean2Tex.Paper
