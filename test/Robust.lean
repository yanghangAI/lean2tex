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
/- A name bound inside a variable line's type does not count as declared; `∀ {n}` after the
colon and a variable command over two lines declare their names. -/
section
variable (g : ℕ → ℕ) (hg : ∀ t, g t ≤ t + 1)
theorem robust_bound_on_var : 0 ≤ t ^ 2 := sorry
end
theorem robust_implicit_forall : ∀ {n : ℕ}, n ≤ n + 1 := sorry
section
variable {c : ℕ}
  {d : ℕ}
theorem robust_multiline_var : c ≤ c + d := sorry
end

/-- A leading minus binds like Lean's: `-2 * (n + 1)` is `(-2) * (n + 1)` (Mathlib's Riemann line),
and `-(2 * x)` is printed with brackets. -/
theorem robust_neg_mul (s : ℂ) (n : ℕ) : s = -2 * (n + 1) := sorry
theorem robust_neg_of_mul (x : ℤ) : -(2 * x) = -2 * x := sorry
