import Mathlib
open Nat

theorem wilson (n : ℕ) (hn : 1 < n) :
    n.Prime ↔ (n - 1)! % n = n - 1 := sorry

