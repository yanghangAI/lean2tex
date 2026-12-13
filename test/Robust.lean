import Mathlib
import Lean2Tex

/-! Statements lean2tex can't read back must fail alone, as ✗, without errors in the file
and without stopping the theorems after them (`test/robust_test.py` runs this file). -/

theorem robust_tsum : ∑' n : ℕ, (1 : ℝ) / ((n : ℝ) + 1) ^ 2 = Real.pi ^ 2 / 6 := sorry
theorem robust_rpow : ∀ x : ℝ, (x ^ ((1 : ℝ) / 3)) ^ 3 = x := sorry
theorem robust_after (n : ℕ) (h : 0 < n) : n - 1 + 1 = n := sorry

/-! A definition with hidden type parameters (`{α : Sort u}`), as in the Verso manual's
Cantor example: printed "α a type", read back with `@` and `Sort _`. -/
namespace Cantor
def Surjective (f : α → β) := ∀ y, ∃ x, f x = y
theorem robust_cantor (f : S → (S → Prop)) : ¬ Surjective f := sorry
end Cantor

/-! Variables the file never declares (Lean adds them by itself): warned, not refused.
A variable line, the theorem's own brackets, and a `∀` after the colon give no warning. -/
theorem robust_undeclared : 0 ≤ x ^ 2 := sorry
section
variable (y : ℝ)
theorem robust_declared : 0 ≤ y ^ 2 := sorry
end
theorem robust_own {a : ℕ} : ∀ n : ℕ, a ≤ a + n := sorry
