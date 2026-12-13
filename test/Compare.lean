import Mathlib

/-! Statements for `test/compare_test.py`: the comparison with the theorem you meant, and
the quick probe (true for free, conditions that never hold). -/

/-- p and p + 2 are both prime -/
def TwinPrime (p : ℕ) : Prop := p.Prime ∨ (p + 2).Prime
theorem twin_primes : Set.Infinite {p : ℕ | TwinPrime p} := sorry
theorem B : ∀ n : ℕ, 0 < n → n + 1 ∣ n ^ 2 + 1 → n = 1 := sorry
theorem never (x : ℝ) (h1 : 0 < x) (h2 : x < 0) : x = 5 := sorry
theorem bdd (f : ℝ → ℝ) (hf : Continuous f)
    (hp : ∀ x, f (x + 1) = f x) : ∀ x, ∃ M : ℝ, |f x| ≤ M := sorry
-- the solution-set form: printed as ⊆, never as an answer-shaped sentence
theorem lin (x : ℤ) (h : x + 1 = 0) : x = -1 := sorry
theorem sqrt_eq (x : ℝ) (h : Real.sqrt (x + 2) = x) : x = 2 ∨ x = -1 := sorry
-- a function on ℕ is printed as a sequence; other functions keep ↦
theorem seq_sum : Summable (fun n : ℕ => 1 / n ^ 2) := sorry
theorem real_fn : Continuous (fun x : ℝ => x ^ 2) := sorry
