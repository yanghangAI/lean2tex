import Mathlib
open Nat

/-- For $n > 1$: $n$ is prime $\iff (n-1)! \equiv -1 \pmod n$. -/
theorem wilson (n : ℕ) (hn : 1 < n) :
    n.Prime ↔ (n - 1)! % n = n - 1 := sorry

