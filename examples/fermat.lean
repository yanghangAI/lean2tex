import Mathlib

/-- For $n > 2$ there are no positive integers $x, y, z$ with $x^n + y^n = z^n$. -/
theorem flt (x y z n : ℕ) (hn : 2 < n) :
    x ^ n + y ^ n ≠ z ^ n := sorry

