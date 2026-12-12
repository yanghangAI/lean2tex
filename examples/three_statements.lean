import Mathlib

theorem A : ∃ n : ℕ, 0 < n ∧ n + 1 ∣ n ^ 2 + 1 := sorry
theorem B : ∀ n : ℕ, 0 < n → n + 1 ∣ n ^ 2 + 1 → n = 1 := sorry
theorem C : {n : ℕ | 0 < n ∧ n + 1 ∣ n ^ 2 + 1} = {1} := sorry

