import Mathlib

/-- Find all $n > 0$ with $n + 1 \mid n^2 + 1$. Answer: $n = 1$. -/
theorem A : ∃ n : ℕ, 0 < n ∧ n + 1 ∣ n ^ 2 + 1 := sorry
/-- Find all $n > 0$ with $n + 1 \mid n^2 + 1$. Answer: $n = 1$. -/
theorem B : ∀ n : ℕ, 0 < n → n + 1 ∣ n ^ 2 + 1 → n = 1 := sorry
/-- Find all $n > 0$ with $n + 1 \mid n^2 + 1$. Answer: $n = 1$. -/
theorem C : {n : ℕ | 0 < n ∧ n + 1 ∣ n ^ 2 + 1} = {1} := sorry

