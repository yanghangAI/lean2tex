import Mathlib

/-- For every natural number $n$: if $2 \mid n$ and $3 \mid n$, then $6 \mid n$. -/
theorem div_1 : ∀ n : ℕ, 2 ∣ n → 3 ∣ n → 6 ∣ n := sorry

/-- For every natural number $n$: if $2 \mid n$ and $3 \mid n$, then $6 \mid n$. -/
theorem div_2 : ∀ n : ℕ, (2 ∣ n → 3 ∣ n) → 6 ∣ n := sorry

