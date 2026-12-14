import Mathlib

/-!
# lean2tex: a Lean statement as textbook maths, checked by Lean

`#paper name` shows the statement of a theorem as typeset maths (its "paper form"),
and `#paper` alone does every theorem in the file. No AI is involved, and you do
not have to trust the code that writes the maths:

1. the printer writes the paper form by fixed rules (not trusted);
2. a separate reader turns the paper form back into Lean, one symbol at a time
   (its table is below, at "The reader");
3. Lean checks that what the reader read is the same statement as the one in the file.

Only paper forms that pass are shown as maths; the rest get ✗. What you trust: Lean, and the reader, which
follows a short, fixed symbol table. The reader's code is tested (`test/Planted.lean`)
but not proved to follow its table. The meaning of each symbol, junk values included,
is proved in `Lean2Tex/Facts.lean`.

Only what can be checked this way is translated: logic, variables and types,
numbers, arithmetic, relations, and a small table of notation. Every other name
stays as its Lean name, in typewriter type: what Mathlib means by it is for you
to check (hover it). Definitions made in the same file are unfolded below the
paper form and checked the same way.

How to read a paper form:
* it is written in sentences: "for every x ∈ ℝ we have …", "there is y ∈ ℝ such that …",
  "if A and B, then C", "there are no p, q ∈ ℕ such that …";
* "for every", "there is" and "then" reach to the end of the sentence; an "if … then"
  or a "⟺" after "for every … we have" or "there is … such that" is in brackets, to show it;
  "for every ε > 0" and `[a, b]` are over ℝ unless another type is written;
* in "if A and B, then C", A and B are separate assumptions (Lean's `A → B → C`);
* a statement inside another one gets brackets;
* on ℕ, `⌊a/b⌋` is Lean's `a / b` and `a ∸ b` (dot minus) is Lean's `a - b`;
  a fraction and a plain minus are never ℕ's.

Source, docs and license (Apache-2.0): https://github.com/yanghangAI/lean2tex
-/

/-! ## The paper's own operations

The reader maps a paper symbol to one of these where Lean's own symbol could mean
something a paper would not. Each accepts only the types where the paper meaning
holds: a plain minus is never ℕ's subtraction, a fraction never ℕ's division. -/

namespace Lean2Tex.Paper

/-- paper `a - b`: subtraction in an additive group (never ℕ's, which stops at 0) -/
abbrev sub {α : Type*} [AddGroup α] (a b : α) : α := a - b
/-- paper `a ∸ b` (dot minus): Lean's subtraction on ℕ -/
abbrev nsub (a b : ℕ) : ℕ := a - b
/-- paper `a/b` (a fraction): division in a division ring such as ℚ, ℝ, ℂ -/
abbrev div {α : Type*} [DivisionRing α] (a b : α) : α := a / b
/-- paper `⌊a/b⌋`: Lean's division on ℕ -/
abbrev ndiv (a b : ℕ) : ℕ := a / b
/-- paper `a div b`: Lean's division on ℤ -/
abbrev idiv (a b : ℤ) : ℤ := a / b

end Lean2Tex.Paper

/-! ## The printer (not trusted: every paper form it writes is checked) -/

namespace Lean2Tex.Print

open Lean Meta Elab Command

structure St where
  words : Array String := #[]
  junk : Array String := #[]
  casts : Array String := #[]
  raw : Array String := #[]
  defs : Array Name := #[]
  names : Array Name := #[]   -- Lean names kept as they are (step 4)
  nums : Array (String × String) := #[]   -- (type, term): what the numbers are computed in (step 5)

abbrev M := StateT St MetaM

private def pushU (a : Array String) (s : String) : Array String :=
  if a.contains s then a else a.push s

def noteWord (s : String) : M Unit := modify fun st => { st with words := pushU st.words s }
def noteName (c : Name) : M Unit :=
  modify fun st => { st with names := if st.names.contains c then st.names else st.names.push c }
def noteJunk (s : String) : M Unit := modify fun st => { st with junk := pushU st.junk s }
def noteCast (s : String) : M Unit := modify fun st => { st with casts := pushU st.casts s }
def noteRaw (s : String) : M Unit := modify fun st => { st with raw := pushU st.raw s }
def noteDef (n : Name) : M Unit := modify fun st =>
  if st.defs.contains n then st else { st with defs := st.defs.push n }

/-- A rendered piece: LaTeX, its precedence (higher binds tighter), and whether
it is a logic compound (quantifier or connective). -/
structure R where
  s : String
  p : Nat
  logic : Bool := false

def atom (s : String) : R := { s, p := 100 }

def paren (r : R) : String :=
  if r.logic then "\\bigl(" ++ r.s ++ "\\bigr)" else "\\left(" ++ r.s ++ "\\right)"

def need (r : R) (n : Nat) : String := if r.p < n then paren r else r.s

/-- binary logic connective: ↔ (10), ∨ (30), ∧ (35) -/
def binaryLogic (r : R) : Bool := r.logic && 10 ≤ r.p && r.p < 40

def greek : List (Char × String) :=
  [('α', "\\alpha"), ('β', "\\beta"), ('γ', "\\gamma"), ('δ', "\\delta"),
   ('ε', "\\varepsilon"), ('ζ', "\\zeta"), ('η', "\\eta"), ('θ', "\\theta"),
   ('ι', "\\iota"), ('κ', "\\kappa"), ('λ', "\\lambda"), ('μ', "\\mu"), ('ν', "\\nu"),
   ('ξ', "\\xi"), ('ρ', "\\rho"), ('σ', "\\sigma"), ('τ', "\\tau"),
   ('φ', "\\varphi"), ('χ', "\\chi"), ('ψ', "\\psi"), ('ω', "\\omega"),
   ('Γ', "\\Gamma"), ('Δ', "\\Delta"), ('Σ', "\\Sigma"), ('Ω', "\\Omega")]

def subDigit (c : Char) : Option Char :=
  if '₀' ≤ c && c ≤ '₉' then some (Char.ofNat (c.toNat - '₀'.toNat + '0'.toNat)) else none

def escTeX (s : String) : String :=
  s.foldl (fun acc c => acc ++ match c with
    | '_' => "\\_" | '#' => "\\#" | '%' => "\\%" | '&' => "\\&" | '$' => "\\$"
    | '{' => "\\{" | '}' => "\\}" | '^' => "\\^{}" | '~' => "\\~{}"
    | '\\' => "\\backslash{}"
    | c => c.toString) ""

/-- A variable's name as LaTeX: `ε` → `\varepsilon`, `x₁` → `x_{1}`, `hx` → `\mathit{hx}`. -/
def varTeX (n : Name) : String := Id.run do
  let s := n.eraseMacroScopes.toString (escape := false)
  let mut base := ""
  let mut letters := 0
  let mut sub := ""
  let mut primes := ""
  let mut afterMacro := false
  for c in s.toList do
    if afterMacro && c.isAlpha then base := base ++ " "
    afterMacro := false
    if let some d := subDigit c then
      sub := sub.push d
    else if c == '\'' then
      primes := primes ++ "'"
    else if let some (_, g) := greek.find? (·.1 == c) then
      base := base ++ g
      afterMacro := true
      letters := letters + 1
    else if c == '_' then
      base := base ++ "\\_"
      letters := letters + 1
    else
      base := base.push c
      letters := letters + 1
  let b := if letters > 1 then "\\mathit{" ++ base ++ "}" else base
  let sb := if sub.isEmpty then "" else "_{" ++ sub ++ "}"
  return b ++ sb ++ primes

/-- A Lean name kept as it is, in typewriter type. -/
def nameTeX (n : Name) : String :=
  -- `{.}`: a dot without the space maths typesetting puts after punctuation
  "\\mathtt{" ++ (escTeX (n.toString (escape := false))).replace "." "{.}" ++ "}"

/-- The explicit arguments of an application (the ones you write), leaving out
an optional argument that has its default value (`Summable f` has a hidden
second argument, the way of summing, by default the usual one). -/
def explicitArgs (e : Expr) : MetaM (Array Expr) := do
  let fn := e.getAppFn
  let args := e.getAppArgs
  let mut ty ← inferType fn
  let mut out := #[]
  for i in [:args.size] do
    if !ty.isForall then ty ← whnf ty
    match ty with
    | .forallE _ bt body bi =>
      if bi.isExplicit then
        let isDefault ← if bt.isOptParam then isDefEq bt.appArg! args[i]! else pure false
        unless isDefault do out := out.push args[i]!
      ty := body.instantiate1 args[i]!
    | _ => out := out.push args[i]!
  return out

/-- Is `t` a relation with `x` on its left (`x > 0`, `x ∈ S`, ...)? Lean writes
`∀ ε > 0, P` as `∀ ε, ε > 0 → P`, and `∃ δ > 0, P` as `∃ δ, δ > 0 ∧ P`. -/
def isBoundRel (t x : Expr) : MetaM Bool := do
  let some c := t.getAppFn.constName? | return false
  if [``GT.gt, ``LT.lt, ``GE.ge, ``LE.le, ``Ne].contains c then
    let xs ← explicitArgs t
    return xs.size == 2 && xs[0]! == x
  if c == ``Membership.mem then
    let xs ← explicitArgs t
    return xs.size == 2 && xs[1]! == x
  return false

def isNonzeroLit (e : Expr) : Bool :=
  match e.consumeMData with
  | .app (.app (.app (.const ``OfNat.ofNat _) _) (.lit (.natVal n))) _ => n != 0
  | .lit (.natVal n) => n != 0
  | _ => false

def isLitOne (e : Expr) : Bool :=
  match e.consumeMData with
  | .app (.app (.app (.const ``OfNat.ofNat _) _) (.lit (.natVal 1))) _ => true
  | _ => false

def isConstType (t : Expr) (n : Name) : Bool := t.consumeMData.isConstOf n

inductive Item where
  /-- `∀ x ∈ D` / `∃ x ∈ D`, or with a bound: `∀ ε > 0`; dom "TYPE": a type variable -/
  | q (all : Bool) (v : String) (dom : String) (sep : String) (bound : Option String)
  /-- an assumption -/
  | hyp (s : String)
  deriving Inhabited

def Item.isQ : Item → Bool | .q .. => true | _ => false
def Item.isEx : Item → Bool | .q false .. => true | _ => false
def Item.hypStr : Item → String | .hyp s => s | _ => ""

def quantRun (qs : Array Item) : String := Id.run do
  let mut parts : Array String := #[]
  let mut exs : Array Bool := #[]  -- is each part a "there is"?
  let mut i := 0
  while i < qs.size do
    match qs[i]! with
    | .q all v dom sep bound =>
      -- in words, as a mathematician writes it: "for every x ∈ ℝ", "there is δ > 0"
      let word (many : Bool) : String :=
        if all then (if many then "\\text{for all } " else "\\text{for every } ")
        else (if many then "\\text{there are } " else "\\text{there is } ")
      if dom == "TYPE" then
        parts := parts.push ((if all then "\\text{for every type } " else "\\text{there is a type } ") ++ v)
        exs := exs.push (!all)
        i := i + 1
      else match bound with
      | some b =>
        parts := parts.push (word false ++ b)
        exs := exs.push (!all)
        i := i + 1
      | none =>
        let mut vs := #[v]
        let mut j := i + 1
        while j < qs.size do
          match qs[j]! with
          | .q all' v' dom' _ none =>
            if all' == all && dom' == dom then
              vs := vs.push v'
              j := j + 1
            else break
          | _ => break
        parts := parts.push (word (vs.size > 1) ++ ", ".intercalate vs.toList ++ " " ++ sep ++ dom)
        exs := exs.push (!all)
        i := j
    | _ => i := i + 1
  -- "there is δ > 0 such that for every y …": every "there is" gets its "such that"
  -- ("for every ε > 0 there is δ > 0" needs no word between)
  let mut out := ""
  for k in [0:parts.size] do
    out := out ++ parts[k]!
    if k + 1 < parts.size then
      out := out ++ (if exs[k]! then "\\text{ such that } " else "\\ ")
  return out

def runEnd (items : Array Item) (i : Nat) (q : Bool) : Nat := Id.run do
  let mut j := i
  while j < items.size && items[j]!.isQ == q do j := j + 1
  return j

partial def fmtItems (items : Array Item) (i : Nat) (body : R) : String :=
  if i < items.size then
    if items[i]!.isQ then
      let j := runEnd items i true
      let run := items.extract i j
      let rest := fmtItems items j body
      -- an if-then (or a ⟺) after a quantifier is where readers go wrong: they
      -- read "for every ε > 0: if x ≤ ε, then x ≤ 0" as "if x ≤ ε for every ε > 0, then
      -- x ≤ 0". So bracket it, after ∀ and ∃ alike: "for every ε > 0 we have (if x ≤ ε, then x ≤ 0)"
      let restCompound := (j < items.size) || (binaryLogic body && body.p < 30)
      let rest := if restCompound then "\\bigl(" ++ rest ++ "\\bigr)" else rest
      -- "for every x ∈ ℝ we have …", "there is y ∈ ℝ such that …"
      let close := if run.back!.isEx then "\\text{ such that } " else "\\text{ we have } "
      quantRun run ++ close ++ rest
    else
      let j := runEnd items i false
      -- an assumption that is itself an "and" is bracketed (see walk), so a plain
      -- "and" here separates assumptions: "if A and B, then C" is A → B → C
      let hs := (items.extract i j).map Item.hypStr
      let rest :=
        if j == items.size then (if binaryLogic body then paren body else body.s)
        else fmtItems items j body
      "\\text{if } " ++ "\\text{ and }".intercalate hs.toList ++ "\\text{, then } " ++ rest
  else body.s

def finishItems (items : Array Item) (body : R) : R :=
  if items.isEmpty then body
  else { s := fmtItems items 0 body, p := if items[0]!.isQ then 1 else 20, logic := true }

def isLocalDef (c : Name) : MetaM Bool := do
  let env ← getEnv
  if (env.getModuleIdxFor? c).isSome then return false
  match env.find? c with
  | some (.defnInfo _) => return true
  | _ => return false

mutual

partial def typeTeX (t : Expr) : M String := do
  let t ← instantiateMVars t
  let t := t.consumeMData
  if t.isConstOf ``Nat then return "\\mathbb{N}"
  if t.isConstOf ``Int then return "\\mathbb{Z}"
  if t.isConstOf ``Rat then return "\\mathbb{Q}"
  if t.isConstOf ``Real then return "\\mathbb{R}"
  if t.isConstOf ``Complex then return "\\mathbb{C}"
  if t.isProp then return "\\mathrm{Prop}"
  if let .fvar id := t then return varTeX (← id.getUserName)
  if t.isArrow then
    let a ← typeTeX t.bindingDomain!
    let b ← typeTeX t.bindingBody!
    let a := if t.bindingDomain!.isArrow then "\\left(" ++ a ++ "\\right)" else a
    return a ++ " \\to " ++ b
  if let .const c _ := t.getAppFn then
    let xs ← explicitArgs t
    noteName c
    if xs.isEmpty then return nameTeX c
    return nameTeX c ++ "(" ++ (← renderArgs xs) ++ ")"
  let f ← ppExpr t
  noteRaw (toString f)
  return "\\texttt{" ++ escTeX (toString f) ++ "}"

partial def render (e : Expr) : M R := do
  let e ← instantiateMVars e
  let e := e.headBeta.consumeMData
  match e with
  | .fvar id => return atom (varTeX (← id.getUserName))
  | .lit (.natVal n) => return atom (toString n)
  | .sort _ => return atom (← typeTeX e)
  | .forallE .. =>
    if ← isProp e then walk e #[] else return atom (← typeTeX e)
  | .lam n t b _ =>
    let dom ← typeTeX t
    withLocalDeclD n t fun x => do
      let body := b.instantiate1 x
      let r ← render body
      -- a function on ℕ with values (not statements) is a sequence: (t)_{n ∈ ℕ}
      if t.consumeMData.isConstOf ``Nat && !(← isProp body) then
        return atom ("\\left(" ++ r.s ++ "\\right)_{" ++ varTeX n ++ " \\in " ++ dom ++ "}")
      return { s := varTeX n ++ " \\in " ++ dom ++ " \\mapsto " ++ r.s, p := 5 }
  | _ =>
    if e.isAppOfArity ``Exists 2 then return ← walk e #[]
    if (← isType e) && !(← isProp e) then return atom (← typeTeX e)
    renderApp e

/-- Walk a run of binders (∀, assumptions, ∃) and print it as one line. -/
partial def walk (e : Expr) (items : Array Item) : M R := do
  let e := (← instantiateMVars e).headBeta.consumeMData
  match e with
  | .forallE n t b bi =>
    if !(← isProp e) then return finishItems items (atom (← typeTeX e))
    let t' := t.consumeMData
    if (← isProp t) || bi.isInstImplicit then
      -- an assumption, or an instance such as [Group G]
      let r ← render t
      let h := if r.logic && r.p < 40 then paren r else r.s
      withLocalDecl n bi t fun x => walk (b.instantiate1 x) (items.push (.hyp h))
    else if t'.isSort then
      let dom := if t'.isProp then "\\mathrm{Prop}" else "TYPE"
      withLocalDecl n bi t fun x =>
        walk (b.instantiate1 x) (items.push (.q true (varTeX n) dom "\\in " none))
    else
      let dom ← typeTeX t
      let sep := if t'.isArrow then "\\colon " else "\\in "
      withLocalDecl n bi t fun x => do
        let b' := (b.instantiate1 x).consumeMData
        if let .forallE _ t2 b2 _ := b' then
          if !b2.hasLooseBVars && (← isBoundRel t2 x) then
            if let some bnd ← boundStr t2 t dom then
              return ← walk b2 (items.push (.q true (varTeX n) dom sep (some bnd)))
        walk b' (items.push (.q true (varTeX n) dom sep none))
  | _ =>
    if e.isAppOfArity ``Exists 2 then
      let α := e.appFn!.appArg!
      let p := e.appArg!
      let n := match p.consumeMData with | .lam n' .. => n' | _ => `x
      let dom ← typeTeX α
      let sep := if α.consumeMData.isArrow then "\\colon " else "\\in "
      withLocalDeclD n α fun x => do
        let body := (mkApp p x).headBeta.consumeMData
        if body.isAppOfArity ``And 2 then
          let t2 := body.appFn!.appArg!
          if ← isBoundRel t2 x then
            if let some bnd ← boundStr t2 α dom then
              return ← walk body.appArg! (items.push (.q false (varTeX n) dom sep (some bnd)))
        walk body (items.push (.q false (varTeX n) dom sep none))
    else
      return finishItems items (← render e)

/-- `ε > 0` as a bound, with its type always written (`ε > 0 in ℝ`, `n > 0 in ℕ`): no reader
should have to know that an unmarked variable is real.
A set bound `x ∈ S` only when the reader can tell x's type from S. -/
partial def boundStr (rel ty : Expr) (dom : String) : M (Option String) := do
  let r ← render rel
  if rel.isAppOf ``Membership.mem then
    let xs ← explicitArgs rel
    let s := xs[0]!.consumeMData
    -- [a, b] is read as a real interval; a set-builder carries its type
    if (s.isAppOf ``Set.Icc && isConstType ty ``Real) || s.isAppOf ``Set.ofPred then
      return some r.s
    return none
  return some (r.s ++ "\\text{ in }" ++ dom)

partial def renderArgs (xs : Array Expr) : M String := do
  let rs ← xs.mapM render
  -- a function (x ↦ …) as an argument gets its own brackets
  return ", ".intercalate (rs.toList.map fun r => if r.p < 10 then paren r else r.s)

partial def renderApp (e : Expr) : M R := do
  let fn := e.getAppFn.consumeMData
  let args := e.getAppArgs
  match fn with
  | .fvar id =>
    let f := varTeX (← id.getUserName)
    if args.isEmpty then return atom f
    return atom (f ++ "(" ++ (← renderArgs args) ++ ")")
  | .const c _ =>
    let r ← renderConst c e args
    noteNumbers c e r
    return r
  | _ =>
    let f ← ppExpr e
    noteRaw (toString f)
    return atom ("\\texttt{" ++ escTeX (toString f) ++ "}")

partial def renderConst (c : Name) (e : Expr) (args : Array Expr) : M R := do
  -- numerals
  if c == ``OfNat.ofNat && args.size == 3 then
    if let .lit (.natVal n) := args[1]!.consumeMData then return atom (toString n)
  let xs ← explicitArgs e
  let rel (op : String) : M R := do
    let a ← render xs[0]!
    let b ← render xs[1]!
    return { s := need a 51 ++ " " ++ op ++ " " ++ need b 51, p := 50 }
  let ty := if args.size > 0 then args[0]! else e
  match c, xs.size with
  | ``True, 0 => return atom "\\text{true}"
  | ``False, 0 => return atom "\\text{false}"
  | ``Not, 1 =>
    let r ← render xs[0]!
    -- ¬ ∃ x, P: "there is no x such that P" (the no takes in everything after it)
    for (a, b) in [("\\text{there is } ", "\\text{there is no } "),
                   ("\\text{there are } ", "\\text{there are no } ")] do
      if xs[0]!.consumeMData.isAppOfArity ``Exists 2 && r.s.startsWith a then
        return { s := b ++ (r.s.drop a.length).toString, p := 1, logic := true }
    let s := if r.p ≥ 100 || (r.logic && r.p == 40) then r.s
      else "\\bigl(" ++ r.s ++ "\\bigr)"
    return { s := "\\neg " ++ s, p := 40, logic := true }
  | ``And, 2 | ``Or, 2 =>
    -- `A ∧ B ∧ C` is `A ∧ (B ∧ C)`: print the run flat (the grouping changes nothing)
    let mut parts : Array String := #[]
    let mut cur := e
    while cur.consumeMData.isAppOfArity c 2 do
      let cur' := cur.consumeMData
      let r ← render cur'.appFn!.appArg!
      parts := parts.push (if r.logic then paren r else r.s)
      cur := cur'.appArg!
    let r ← render cur
    parts := parts.push (if r.logic then paren r else r.s)
    let word := if c == ``And then "\\text{ and }" else "\\text{ or }"
    return { s := word.intercalate parts.toList, p := if c == ``And then 35 else 30, logic := true }
  | ``Iff, 2 =>
    let a ← render xs[0]!
    let b ← render xs[1]!
    let f (r : R) := if r.logic then paren r else r.s
    return { s := f a ++ " \\iff " ++ f b, p := 10, logic := true }
  | ``Eq, 2 => rel "="
  | ``Ne, 2 => rel "\\neq"
  | ``LT.lt, 2 => rel "<"
  -- on sets, Mathlib's `⊆` is its `≤`: write it as the paper does
  | ``LE.le, 2 => rel (if (args.getD 0 default).isAppOf ``Set then "\\subseteq" else "\\le")
  | ``GT.gt, 2 => rel ">"
  | ``GE.ge, 2 => rel "\\ge"
  | ``Dvd.dvd, 2 => rel "\\mid"
  | ``HasSubset.Subset, 2 => rel "\\subseteq"
  | ``Membership.mem, 2 =>
    let s ← render xs[0]!
    let a ← render xs[1]!
    return { s := need a 51 ++ " \\in " ++ need s 51, p := 50 }
  | ``HAdd.hAdd, 2 =>
    let a ← render xs[0]!
    let b ← render xs[1]!
    return { s := need a 65 ++ " + " ++ need b 66, p := 65 }
  | ``HSub.hSub, 2 =>
    let a ← render xs[0]!
    let b ← render xs[1]!
    if isConstType ty ``Nat then
      noteJunk "Subtraction on ℕ: $a \\mathbin{\\dot-} b$ is Lean's `a - b` on ℕ, which is $0$ when $b > a$ (so $2 \\mathbin{\\dot-} 5 = 0$)."
      return { s := need a 65 ++ " \\mathbin{\\dot-} " ++ need b 66, p := 65 }
    return { s := need a 65 ++ " - " ++ need b 66, p := 65 }
  | ``HMul.hMul, 2 =>
    let a ← render xs[0]!
    let b ← render xs[1]!
    let bs := need b 71
    let juxt := a.s.all Char.isDigit && a.s.length > 0 &&
      (bs.front.isAlpha || bs.startsWith "\\left(")
    return { s := need a 70 ++ (if juxt then " " else " \\cdot ") ++ bs, p := 70 }
  | ``HDiv.hDiv, 2 =>
    let a ← render xs[0]!
    let b ← render xs[1]!
    if isConstType ty ``Nat then
      noteJunk "Division on ℕ: $\\lfloor a/b \\rfloor$ is Lean's `a / b` on ℕ: it rounds down ($1/2 = 0$), and $a/0 = 0$."
      return atom ("\\left\\lfloor \\frac{" ++ a.s ++ "}{" ++ b.s ++ "} \\right\\rfloor")
    if isConstType ty ``Int then
      noteJunk "Division on ℤ: $a \\mathbin{\\mathrm{div}} b$ is Lean's `a / b` on ℤ: it rounds (so $1/2 = 0$), and $a/0 = 0$."
      return { s := need a 70 ++ " \\mathbin{\\mathrm{div}} " ++ need b 71, p := 70 }
    if !isNonzeroLit xs[1]! then
      noteJunk "Division: Lean's $x/0$ is $0$. Check what happens where a denominator is $0$."
    return { s := "\\frac{" ++ a.s ++ "}{" ++ b.s ++ "}", p := 79 }
  | ``HMod.hMod, 2 =>
    let a ← render xs[0]!
    let b ← render xs[1]!
    if !isNonzeroLit xs[1]! then
      noteJunk "Remainder: Lean's $n \\bmod 0$ is $n$."
    return { s := need a 70 ++ " \\bmod " ++ need b 71, p := 70 }
  | ``HPow.hPow, 2 =>
    let a ← render xs[0]!
    let b ← render xs[1]!
    if args.size > 1 && isConstType args[1]! ``Real && isConstType ty ``Real then
      noteJunk "Real powers: for $x < 0$, Lean's $x^y$ with $y \\in \\mathbb{R}$ is a junk value (not the real root you may expect)."
    return { s := need a 81 ++ "^{" ++ b.s ++ "}", p := 80 }
  | ``Neg.neg, 1 =>
    let a ← render xs[0]!
    return { s := "-" ++ need a 76, p := 75 }
  | ``Inv.inv, 1 =>
    let a ← render xs[0]!
    noteJunk "Inverse: Lean's $0^{-1}$ is $0$."
    return { s := need a 81 ++ "^{-1}", p := 80 }
  | ``abs, 1 =>
    let a ← render xs[0]!
    return atom ("\\lvert " ++ a.s ++ " \\rvert")
  | ``Nat.factorial, 1 =>
    let a ← render xs[0]!
    return { s := need a 100 ++ "!", p := 90 }
  | ``Nat.cast, 1 | ``Int.cast, 1 | ``Rat.cast, 1 =>
    let a ← render xs[0]!
    let src ← typeTeX (← inferType xs[0]!)
    let tgt ← typeTeX (← inferType e)
    noteCast ("$" ++ a.s ++ "$ is turned from $" ++ src ++ "$ into $" ++ tgt ++ "$ (Lean's print shows `↑` or a type ascription there).")
    return a
  | ``Finset.sum, 2 =>
    let s := xs[0]!
    let f := xs[1]!
    let n := match f.consumeMData with | .lam n .. => n | _ => `i
    let ity := (← inferType s).consumeMData.appArg!
    withLocalDeclD n ity fun i => do
      let body ← render (mkApp f i).headBeta
      let s' := s.consumeMData
      let sub ← if s'.isAppOfArity ``Finset.range 1 then do
          let k := s'.appArg!.consumeMData
          -- `range (k + 1)` = {0, …, k}; `range n` = {0, …, n - 1}
          let top ← if k.isAppOfArity ``HAdd.hAdd 6 && isLitOne k.appArg! then
              pure (← render k.appFn!.appArg!).s
            else
              let r ← render k
              pure ((if r.p ≥ 100 then r.s else "\\left(" ++ r.s ++ "\\right)") ++ " - 1")
          pure ("_{" ++ varTeX n ++ "=0}^{" ++ top ++ "}")
        else do
          let r ← render s
          pure ("_{" ++ varTeX n ++ " \\in " ++ r.s ++ "}")
      return { s := "\\sum" ++ sub ++ " " ++ need body 70, p := 64 }
  | ``Set.ofPred, 1 =>
    let p := xs[0]!
    let n := match p.consumeMData with | .lam n .. => n | _ => `x
    let α ← match (← inferType p).consumeMData with
      | .forallE _ t _ _ => pure t
      | _ => inferType p
    let dom ← typeTeX α
    withLocalDeclD n α fun x => do
      let body ← render (mkApp p x).headBeta
      return atom ("\\{" ++ varTeX n ++ " \\in " ++ dom ++ " : " ++ body.s ++ "\\}")
  | ``Singleton.singleton, 1 =>
    let a ← render xs[0]!
    return atom ("\\{" ++ a.s ++ "\\}")
  | ``Insert.insert, 2 =>
    let a ← render xs[0]!
    let s ← render xs[1]!
    if s.s.startsWith "\\{" && !s.s.contains ':' then
      return atom ("\\{" ++ a.s ++ ", " ++ (s.s.drop 2).toString)
    return { s := "\\{" ++ a.s ++ "\\} \\cup " ++ need s 66, p := 65 }
  | ``Set.Icc, 2 =>
    if isConstType ty ``Real then
      return atom ("[" ++ (← renderArgs xs) ++ "]")
    word c xs
  | ``Real.sqrt, 1 =>
    noteJunk "Square root: Lean's $\\sqrt{x}$ is $0$ for $x < 0$."
    let r ← render xs[0]!
    return atom ("\\sqrt{" ++ r.s ++ "}")
  | ``Real.log, 1 =>
    noteJunk "Log: Lean's $\\log 0 = 0$, and $\\log x = \\log \\lvert x \\rvert$ for $x < 0$."
    let r ← render xs[0]!
    return { s := "\\log " ++ need r 100, p := 90 }
  | ``Real.exp, 1 =>
    let r ← render xs[0]!
    return { s := "\\exp " ++ need r 100, p := 90 }
  | ``Real.pi, 0 => return atom "\\pi"
  | ``deriv, 2 =>
    if xs[0]!.consumeMData.isFVar then
      noteJunk "Derivative: Lean's $f'(x)$ (`deriv f x`) is $0$ where $f$ is not differentiable at $x$."
      let f ← render xs[0]!
      let x ← render xs[1]!
      return atom (f.s ++ "'(" ++ x.s ++ ")")
    word c xs
  | _, _ => word c xs

/-- Step 5: record the type each piece of arithmetic is computed in, and the type of each side
of a relation between numbers, so the reader is told it even when nothing is converted. -/
partial def noteNumbers (c : Name) (e : Expr) (r : R) : M Unit := do
  let numType (ty : Expr) : M (Option String) := do
    let ty := (← instantiateMVars ty).consumeMData
    if [``Nat, ``Int, ``Rat, ``Real, ``Complex].any ty.isConstOf then return some (← typeTeX ty)
    return none
  let push (t s : String) : M Unit := modify fun st =>
    if st.nums.contains (t, s) then st else { st with nums := st.nums.push (t, s) }
  if [``HAdd.hAdd, ``HSub.hSub, ``HMul.hMul, ``HDiv.hDiv, ``HPow.hPow, ``Neg.neg, ``HMod.hMod,
      ``Nat.factorial, ``abs].contains c then
    if let some t ← numType (← inferType e) then push t r.s
  else if [``Eq, ``Ne, ``LT.lt, ``LE.le, ``GT.gt, ``GE.ge, ``Dvd.dvd].contains c then
    for x in ← explicitArgs e do
      if let some t ← numType (← inferType x) then push t (← render x).s

/-- Any other name: kept as its Lean name, in typewriter type. -/
partial def word (c : Name) (xs : Array Expr) : M R := do
  if ← isLocalDef c then
    noteDef c
  else
    noteName c
  if xs.isEmpty then return atom (nameTeX c)
  return atom (nameTeX c ++ "(" ++ (← renderArgs xs) ++ ")")

end

/-- A definition made in this file: its variables, their types, its body (all LaTeX),
whether it is a statement, and its name. -/
def defForm (n : Name) : M (Option (Array String × Array String × String × Bool × String × Array Bool)) := do
  let ci ← getConstInfo n
  let some v := ci.value? | return none
  lambdaTelescope v fun xs body => do
    let mut vs := #[]
    let mut tys := #[]
    let mut shown := #[]
    for x in xs do
      vs := vs.push (varTeX (← x.fvarId!.getUserName))
      let t := (← inferType x).consumeMData
      -- a type parameter (`α : Sort u`, `α : Type u`): "α a type", read back as `Sort _`
      tys := tys.push (← if t.isSort && !t.isProp then pure "TYPE" else typeTeX t)
      -- the paper names the definition with its explicit arguments only, as Lean prints it
      shown := shown.push (← x.fvarId!.getDecl).binderInfo.isExplicit
    let r ← render body
    return some (vs, tys, r.s, ← isProp body, nameTeX n, shown)

end Lean2Tex.Print

/-! ## The reader: a paper form back to Lean (trusted, with Lean itself)

Separate code from the printer above. It reads the LaTeX one symbol at a time by
the fixed table below and writes Lean source; it never guesses: anything outside
its grammar is an error, and the paper form is then reported as not verified.

  \text{for every } x \in T\text{ we have } P   ∀ x : T, P   (reaches to the end; also \text{for every } x \in T:\ P
                                             and \forall x \in T: P)
  \text{for all } x, y \in T\text{ we have } P   ∀ x : T, ∀ y : T, P
  \text{there is } x \in T\text{ such that } P   ∃ x : T, P   (also there are; \exists x \in T: P)
  \text{there is no } x \in T\text{ such that } P   ¬ ∃ x : T, P   (also there are no)
  \text{if } P_1\text{ and }P_2\text{, then } Q   ∀ (_ : P_1), ∀ (_ : P_2), Q   (each P_i bracketed if compound)
  \text{for every type } G\text{ we have } P   ∀ G : Type _, P
  (a sentence may start with a capital: For every, There is, If)
  \exists x \in T: P         ∃ x : T, P
  \forall \text{ type } G: P  ∀ G : Type _, P
  \forall x \in S: P  (S = [a,b] or {..})       ∀ x ∈ S, P        (∃ likewise)
  \forall x > c: P   (also <, \ge, \le, \neq)   ∀ x : ℝ, x > c → P   (∃: x > c ∧ P; read only, never printed)
  \forall x > c \text{ in } T: P                ∀ x : T, x > c → P
  f \colon A \to B           f : A → B
  P_1,\ P_2 \Rightarrow Q    ∀ (_ : P_1), ∀ (_ : P_2), Q   (P_1 and P_2 imply Q)
  \iff, \text{ and }, \text{ or }, \neg       ↔ ∧ ∨ ¬   (and/or never mixed without brackets)
  \bigl( \bigr), \left( \right)              brackets
  = \neq < > \le \ge \mid \in \subseteq      = ≠ < > ≤ ≥ ∣ ∈ ⊆   (also \ne \leq \geq)
  + \cdot, 2x, a^{b}, a^{-1}, -a, n!         + * * ^ ⁻¹ - Nat.factorial
  a - b                      Lean2Tex.Paper.sub   (additive groups only: never ℕ)
  a \mathbin{\dot-} b        Lean2Tex.Paper.nsub  (ℕ, stops at 0)
  \frac{a}{b}                Lean2Tex.Paper.div   (division rings only: never ℕ, ℤ)
  \lfloor \frac{a}{b} \rfloor  Lean2Tex.Paper.ndiv  (ℕ)
  a \mathbin{\mathrm{div}} b   Lean2Tex.Paper.idiv  (ℤ)
  a \bmod b                  a % b
  \lvert a \rvert, \sqrt{a}, \log a, \exp a, \pi    abs, Real.sqrt, Real.log, Real.exp, Real.pi
  f(a, b), f'(a)             f a b, deriv f a
  \sum_{i=0}^{k} t           ∑ i ∈ Finset.range (k + 1), t    (top k - 1: range k)
  \sum_{i \in S} t           ∑ i ∈ S, t
  \{x \in T : P\}, \{a, b\}  {x : T | P}, {a, b}
  [a, b]                     (Set.Icc a b : Set ℝ)
  x \in T \mapsto t          fun x : T => t
  \left(t\right)_{n \in T}    fun n : T => t        (a sequence; printed for T = ℕ)
  \mathbb{N,Z,Q,R,C}, \mathrm{Prop}, A \to B        the types
  \mathtt{Nat{.}Prime}(a, b)  Nat.Prime a b   (a Lean name, kept as it is)
  \texttt{…}                 the Lean text inside, as it is
  \text{true}, \text{false}  True, False
  x, \varepsilon, x_{1}, x', \mathit{hx}            x, ε, x₁, x', hx
-/

namespace Lean2Tex.Read

structure Tok where
  kind : String
  val : String
  deriving Inhabited, BEq

def greekR : List (String × String) :=
  [("alpha", "α"), ("beta", "β"), ("gamma", "γ"), ("delta", "δ"), ("varepsilon", "ε"),
   ("epsilon", "ε"), ("zeta", "ζ"), ("eta", "η"), ("theta", "θ"), ("iota", "ι"),
   ("kappa", "κ"), ("lambda", "λ"), ("mu", "μ"), ("nu", "ν"), ("xi", "ξ"), ("rho", "ρ"),
   ("sigma", "σ"), ("tau", "τ"), ("varphi", "φ"), ("phi", "φ"), ("chi", "χ"),
   ("psi", "ψ"), ("omega", "ω"), ("Gamma", "Γ"), ("Delta", "Δ"), ("Sigma", "Σ"),
   ("Omega", "Ω")]

def bbR : List (String × String) :=
  [("N", "ℕ"), ("Z", "ℤ"), ("Q", "ℚ"), ("R", "ℝ"), ("C", "ℂ")]

def relsR : List (String × String) :=
  [("=", "="), ("<", "<"), (">", ">"), ("\\le", "≤"), ("\\ge", "≥"), ("\\neq", "≠"),
   ("\\mid", "∣"), ("\\in", "∈"), ("\\subseteq", "⊆")]

def boundRelsR : List String := ["<", ">", "\\le", "\\ge", "\\neq"]

def subDigits : List Char := ['₀', '₁', '₂', '₃', '₄', '₅', '₆', '₇', '₈', '₉']

def ofChars (cs : List Char) : String := cs.foldl (·.push ·) ""

/-- The content of a `{…}` group (after its `{`), and what follows its `}`. -/
partial def bracedGroup (cs : List Char) (depth : Nat := 0) (acc : String := "") :
    Option (String × List Char) :=
  match cs with
  | [] => none
  | '\\' :: c :: rest => bracedGroup rest depth ((acc.push '\\').push c)
  | '{' :: rest => bracedGroup rest (depth + 1) (acc.push '{')
  | '}' :: rest => if depth == 0 then some (acc, rest) else bracedGroup rest (depth - 1) (acc.push '}')
  | c :: rest => bracedGroup rest depth (acc.push c)

def fixedToks : List (String × String) :=
  [(",\\ ", "HYPSEP"), ("\\left\\lfloor", "LFLOOR"), ("\\right\\rfloor", "RFLOOR"),
   ("\\left(", "LP"), ("\\right)", "RP"), ("\\bigl(", "BLP"), ("\\bigr)", "BRP"),
   ("\\mathbin{\\dot-}", "DOTMINUS"), ("\\mathbin{\\mathrm{div}}", "IDIV"),
   ("\\{", "LBRACE"), ("\\}", "RBRACE")]

/-- The words of the sentence forms (in `\\text{…}`). -/
def quantWords : List (String × Bool) :=
  [("for every ", true), ("for all ", true), ("there is ", false), ("there are ", false)]
def sentenceWords : List String :=
  quantWords.map (·.1) ++ ["for every type ", "there is a type ", "if ",
    "there is no ", "there are no "]

def groupToks : List (String × String) :=
  [("\\mathtt{", "TT"), ("\\texttt{", "RAW"), ("\\mathit{", "IT"), ("\\mathbb{", "BB"),
   ("\\mathrm{", "RM"), ("\\text{", "TEXT")]

def skipToks : List String := ["\\ ", "\\;", "\\,", "\\qquad", "\\quad"]

partial def tokenize (cs : List Char) (acc : Array Tok := #[]) : Except String (Array Tok) := do
  if cs.isEmpty then return acc
  let starts (p : String) : Bool := cs.take p.length == p.toList
  for (p, k) in fixedToks do
    if starts p then return ← tokenize (cs.drop p.length) (acc.push ⟨k, p⟩)
  for (p, k) in groupToks do
    if starts p then
      match bracedGroup (cs.drop p.length) with
      | some (c, rest) =>
        -- "For every", "If", … at the start of a sentence: the same words
        let c := if k == "TEXT" && sentenceWords.contains (c.decapitalize) then c.decapitalize else c
        return ← tokenize rest (acc.push ⟨k, c⟩)
      | none => throw "a { without its }"
  for p in skipToks do
    if starts p then return ← tokenize (cs.drop p.length) acc
  match cs with
  | [] => return acc
  | c :: rest =>
    if c.isWhitespace then tokenize rest acc
    else if c == '\\' then
      let name := rest.takeWhile Char.isAlpha
      if name.isEmpty then throw "an unknown symbol after \\"
      -- other spellings of the same relation (as people and AIs write them)
      let m := match "\\" ++ ofChars name with
        | "\\ne" => "\\neq" | "\\leq" => "\\le" | "\\geq" => "\\ge" | m => m
      tokenize (rest.drop name.length) (acc.push ⟨"MACRO", m⟩)
    else if c.isDigit then
      let ds := cs.takeWhile Char.isDigit
      tokenize (cs.drop ds.length) (acc.push ⟨"NUM", ofChars ds⟩)
    else if c.isAlpha then tokenize rest (acc.push ⟨"LETTER", c.toString⟩)
    else if "{}()[]^_,:=<>+-!'".contains c then tokenize rest (acc.push ⟨"SYM", c.toString⟩)
    else throw s!"an unknown symbol {c}"

/-- Undo the printer's escaping inside `\mathtt{…}` and `\texttt{…}`. -/
partial def unescape (s : String) : String :=
  let s := (((s.replace "{.}" ".").replace "\\^{}" "^").replace "\\~{}" "~").replace "\\backslash{}" "\\"
  go s.toList ""
where
  go : List Char → String → String
    | '\\' :: c :: rest, acc => go rest (acc.push c)
    | c :: rest, acc => go rest (acc.push c)
    | [], acc => acc

abbrev P := ReaderT (Array Tok) (StateT Nat (Except String))

def peekAt (k : Nat := 0) : P Tok := do
  return (← read).getD ((← get) + k) ⟨"END", ""⟩

def atK (kind : String) (val : Option String := none) (k : Nat := 0) : P Bool := do
  let t ← peekAt k
  return t.kind == kind && (val.isNone || val == some t.val)

def adv : P Tok := do
  let t ← peekAt
  if t.kind == "END" then throw "unexpected end"
  modify (· + 1)
  return t

def expect (kind : String) (val : Option String := none) : P Unit := do
  unless ← atK kind val do throw s!"expected {val.getD kind}, found '{(← peekAt).val}'"
  discard adv

def isRel (t : Tok) : Bool := (t.kind == "SYM" || t.kind == "MACRO") && (relsR.lookup t.val).isSome

def isStop : P Bool := do
  return (← atK "SYM" ",") || (← atK "SYM" ")") || (← atK "RP") || (← atK "BRP") ||
    (← atK "RBRACE") || (← atK "END")

def done : P Unit := do
  unless ← atK "END" do throw s!"left over: '{(← peekAt).val}'"

def lb := "{"
def rb := "}"

mutual

partial def stmt : P String := do
  -- "there is no x such that P": ¬ (∃ x, P), the "no" taking in everything after it
  if (← atK "TEXT" "there is no ") || (← atK "TEXT" "there are no ") then
    let i ← get
    let many := (← adv).val == "there are no "
    let toks ← read
    -- read it as "there is …" and negate the whole
    let t' : Tok := ⟨"TEXT", if many then "there are " else "there is "⟩
    let inner ← withReader (fun _ => toks.set! i t') (do set i; stmt)
    return "(¬ (" ++ inner ++ "))"
  if ← atQuant then
    let bs ← quantRun
    -- "… we have P", "… such that P", or "…: P"
    if (← atK "TEXT" " such that ") || (← atK "TEXT" " we have ") then discard adv else expect "SYM" ":"
    let body ← stmt
    return bs.foldr (fun b acc => b acc) body
  -- "if A and B, then C": A → B → C (an "and" inside an assumption is bracketed)
  if ← atK "TEXT" "if " then
    discard adv
    let mut hs := #[← unary]
    while ← atK "TEXT" " and " do
      discard adv
      hs := hs.push (← unary)
    expect "TEXT" ", then "
    let concl ← stmt
    return String.join (hs.toList.map fun h => "∀ (_ : " ++ h ++ "), ") ++ "(" ++ concl ++ ")"
  let mut hyps := #[← iff]
  while ← atK "HYPSEP" do
    discard adv
    hyps := hyps.push (← iff)
  if ← atK "MACRO" "\\Rightarrow" then
    discard adv
    let concl ← stmt
    return String.join (hyps.toList.map fun h => "∀ (_ : " ++ h ++ "), ") ++ "(" ++ concl ++ ")"
  if hyps.size > 1 then throw "a list of statements with no ⇒ after it"
  return hyps[0]!

partial def atQuant : P Bool := do
  let t ← peekAt
  return (t.kind == "MACRO" && (t.val == "\\forall" || t.val == "\\exists")) ||
    (t.kind == "TEXT" && (sentenceWords.contains t.val) &&
      not (["if ", "there is no ", "there are no "].contains t.val))

partial def quantRun : P (Array (String → String)) := do
  let mut bs : Array (String → String) := #[]
  while ← atQuant do
    let t ← adv
    -- "for every type G" / "there is a type G", or \forall \text{ type } G
    if t.val == "for every type " || t.val == "there is a type " then
      let v ← var
      let q := if t.val == "for every type " then "∀" else "∃"
      bs := bs.push fun b => q ++ " " ++ v ++ " : Type _, " ++ b
      continue
    let all := t.val == "\\forall" || (quantWords.lookup t.val).getD false
    let q := if all then "∀" else "∃"
    if t.kind == "MACRO" && (← atK "TEXT" " type ") then
      discard adv
      let v ← var
      bs := bs.push fun b => q ++ " " ++ v ++ " : Type _, " ++ b
      continue
    let mut vs := #[← var]
    while ← atK "SYM" "," do
      discard adv
      vs := vs.push (← var)
    if ← atK "MACRO" "\\colon" then
      discard adv
      let ty ← type_
      for v in vs do bs := bs.push fun b => q ++ " " ++ v ++ " : " ++ ty ++ ", " ++ b
    else if ← atK "MACRO" "\\in" then
      discard adv
      if (← atK "SYM" "[") || (← atK "LBRACE") then
        if vs.size != 1 then throw "several variables in one set bound"
        let s ← primary
        let v := vs[0]!
        bs := bs.push fun b => q ++ " " ++ v ++ " ∈ " ++ s ++ ", " ++ b
      else
        let ty ← type_
        for v in vs do bs := bs.push fun b => q ++ " " ++ v ++ " : " ++ ty ++ ", " ++ b
    else
      let t ← peekAt
      unless (t.kind == "SYM" || t.kind == "MACRO") && boundRelsR.contains t.val do
        throw s!"a quantifier without a domain, at '{t.val}'"
      if vs.size != 1 then throw "several variables in one bound"
      discard adv
      let op := (relsR.lookup t.val).getD "?"
      let c ← term
      let mut ty := "ℝ"
      if ← atK "TEXT" " in " then
        discard adv
        ty ← type_
      let v := vs[0]!
      if all then
        bs := bs.push fun b => "∀ " ++ v ++ " : " ++ ty ++ ", " ++ v ++ " " ++ op ++ " (" ++ c ++ ") → " ++ b
      else
        bs := bs.push fun b => "∃ " ++ v ++ " : " ++ ty ++ ", " ++ v ++ " " ++ op ++ " (" ++ c ++ ") ∧ " ++ b
  return bs

partial def iff : P String := do
  let a ← orP
  if ← atK "MACRO" "\\iff" then
    discard adv
    let b ← orP
    if ← atK "MACRO" "\\iff" then throw "two ⇔ in a row without brackets"
    return "((" ++ a ++ ") ↔ (" ++ b ++ "))"
  return a

partial def orP : P String := do
  let (a, aAnd) ← andP
  let mut parts := #[a]
  let mut anyAnd := aAnd
  while ← atK "TEXT" " or " do
    discard adv
    let (p, pAnd) ← andP
    parts := parts.push p
    anyAnd := anyAnd || pAnd
  if parts.size == 1 then return a
  if anyAnd then throw "'and' and 'or' mixed without brackets"
  return "(" ++ " ∨ ".intercalate (parts.toList.map fun p => "(" ++ p ++ ")") ++ ")"

partial def andP : P (String × Bool) := do
  let mut parts := #[← unary]
  while ← atK "TEXT" " and " do
    discard adv
    parts := parts.push (← unary)
  if parts.size == 1 then return (parts[0]!, false)
  return ("(" ++ " ∧ ".intercalate (parts.toList.map fun p => "(" ++ p ++ ")") ++ ")", true)

partial def unary : P String := do
  if ← atK "MACRO" "\\neg" then
    discard adv
    return "(¬ (" ++ (← unary) ++ "))"
  if ← atK "BLP" then
    discard adv
    let s ← stmt
    expect "BRP"
    return "(" ++ s ++ ")"
  let left ← term
  let t ← peekAt
  if isRel t then
    discard adv
    let right ← term
    if isRel (← peekAt) then throw "a chain of relations"
    return "((" ++ left ++ ") " ++ (relsR.lookup t.val).getD "?" ++ " (" ++ right ++ "))"
  return left

partial def term : P String := do
  -- a leading minus binds tighter than a product, as in Lean and as the printer writes it:
  -- "-2 \cdot (n + 1)" is (-2) * (n + 1), and -(2 (n + 1)) is printed "-\left(2 (n + 1)\right)"
  let mut left ← if ← atK "SYM" "-" then do
      discard adv
      mul (neg := true)
    else mul
  repeat
    if ← atK "SYM" "+" then
      discard adv
      left := "(" ++ left ++ " + " ++ (← mul) ++ ")"
    else if ← atK "SYM" "-" then
      discard adv
      left := "(Lean2Tex.Paper.sub (" ++ left ++ ") (" ++ (← mul) ++ "))"
    else if ← atK "DOTMINUS" then
      discard adv
      left := "(Lean2Tex.Paper.nsub (" ++ left ++ ") (" ++ (← mul) ++ "))"
    else break
  return left

partial def mul (neg : Bool := false) : P String := do
  let first ← peekAt
  let p0 ← power
  let init := if neg then "(-(" ++ p0 ++ "))" else p0
  let mut left := init
  repeat
    if ← atK "MACRO" "\\cdot" then
      discard adv
      left := "(" ++ left ++ " * " ++ (← power) ++ ")"
    else if ← atK "MACRO" "\\bmod" then
      discard adv
      left := "(" ++ left ++ " % " ++ (← power) ++ ")"
    else if ← atK "IDIV" then
      discard adv
      left := "(Lean2Tex.Paper.idiv (" ++ left ++ ") (" ++ (← power) ++ "))"
    else
      let t ← peekAt
      let startsPrimary := t.kind == "LETTER" || t.kind == "IT" || t.kind == "LP" ||
        (t.kind == "MACRO" && (greekR.lookup (t.val.drop 1).toString).isSome)
      if first.kind == "NUM" && left == init && p0 == first.val && startsPrimary then
        left := "(" ++ left ++ " * " ++ (← power) ++ ")"     -- 2 x, and -2 x
      else break
  return left

partial def power : P String := do
  let base ← postfixP
  if ← atK "SYM" "^" then
    discard adv
    expect "SYM" "{"
    if (← atK "SYM" "-") && (← atK "NUM" "1" 1) && (← atK "SYM" "}" 2) then
      modify (· + 3)
      return "((" ++ base ++ ")⁻¹)"
    let e ← term
    expect "SYM" "}"
    return "((" ++ base ++ ") ^ (" ++ e ++ "))"
  return base

partial def postfixP : P String := do
  let p ← primary
  if ← atK "SYM" "!" then
    discard adv
    return "(Nat.factorial (" ++ p ++ "))"
  return p

partial def var : P String := do
  let t ← peekAt
  let mut name ←
    if t.kind == "LETTER" then do discard adv; pure t.val
    else if t.kind == "IT" then do discard adv; pure (unescape t.val)
    else if t.kind == "MACRO" then
      match greekR.lookup (t.val.drop 1).toString with
      | some g => do discard adv; pure g
      | none => throw s!"expected a variable, found '{t.val}'"
    else throw s!"expected a variable, found '{t.val}'"
  if (← atK "SYM" "_") && (← atK "SYM" "{" 1) && (← atK "NUM" none 2) && (← atK "SYM" "}" 3) then
    let ds := (← peekAt 2).val
    for d in ds.toList do
      name := name.push (subDigits.getD (d.toNat - '0'.toNat) '?')
    modify (· + 4)
  while (← atK "SYM" "'") && !(← atK "SYM" "(" 1) do
    discard adv
    name := name ++ "'"
  return name

partial def args : P (Array String) := do
  expect "SYM" "("
  let mut out := #[← termOrStmt]
  while ← atK "SYM" "," do
    discard adv
    out := out.push (← termOrStmt)
  expect "SYM" ")"
  return out

/-- An argument: a statement or term (for `Fact(P)`), else a type. -/
partial def termOrStmt : P String := do
  let save ← get
  try
    let s ← stmt
    if ← isStop then return s
  catch _ => pure ()
  set save
  type_

partial def appArgs (f : String) : P String := do
  let as ← args
  return "(" ++ f ++ " " ++ " ".intercalate (as.toList.map fun a => "(" ++ a ++ ")") ++ ")"

partial def primary : P String := do
  let t ← peekAt
  if t.kind == "NUM" then
    discard adv
    return t.val
  if t.kind == "LETTER" || t.kind == "IT" ||
      (t.kind == "MACRO" && (greekR.lookup (t.val.drop 1).toString).isSome) then
    let v ← var
    if (← atK "SYM" "'") && (← atK "SYM" "(" 1) then
      discard adv
      let as ← args
      if as.size != 1 then throw "f' with several arguments"
      return "(deriv " ++ v ++ " (" ++ as[0]! ++ "))"
    if ← atK "SYM" "(" then return ← appArgs v
    return v
  if t.kind == "LP" then
    discard adv
    -- a function: x \in T \mapsto t
    let save ← get
    try
      let v ← var
      expect "MACRO" "\\in"
      let ty ← type_
      expect "MACRO" "\\mapsto"
      let body ← termOrStmt
      expect "RP"
      return "(fun " ++ v ++ " : " ++ ty ++ " => " ++ body ++ ")"
    catch _ => pure ()
    set save
    let x ← term
    expect "RP"
    -- a sequence: (t)_{n \in T}
    if (← atK "SYM" "_") && (← atK "SYM" "{" 1) then
      discard adv; discard adv
      let v ← var
      expect "MACRO" "\\in"
      let ty ← type_
      expect "SYM" "}"
      return "(fun " ++ v ++ " : " ++ ty ++ " => " ++ x ++ ")"
    return "(" ++ x ++ ")"
  if t.kind == "LFLOOR" then
    discard adv
    expect "MACRO" "\\frac"
    let a ← bracedTerm
    let b ← bracedTerm
    expect "RFLOOR"
    return "(Lean2Tex.Paper.ndiv (" ++ a ++ ") (" ++ b ++ "))"
  if t.kind == "MACRO" then
    if t.val == "\\frac" then
      discard adv
      let a ← bracedTerm
      let b ← bracedTerm
      return "(Lean2Tex.Paper.div (" ++ a ++ ") (" ++ b ++ "))"
    if t.val == "\\lvert" then
      discard adv
      let x ← term
      expect "MACRO" "\\rvert"
      return "(abs (" ++ x ++ "))"
    if t.val == "\\sqrt" then
      discard adv
      return "(Real.sqrt (" ++ (← bracedTerm) ++ "))"
    if t.val == "\\log" || t.val == "\\exp" then
      discard adv
      let f := if t.val == "\\log" then "Real.log" else "Real.exp"
      return "(" ++ f ++ " (" ++ (← postfixP) ++ "))"
    if t.val == "\\pi" then
      discard adv
      return "Real.pi"
    if t.val == "\\sum" then return ← sumP
  if t.kind == "LBRACE" then return ← setP
  if t.kind == "SYM" && t.val == "[" then
    discard adv
    let a ← term
    expect "SYM" ","
    let b ← term
    expect "SYM" "]"
    return "(Set.Icc (" ++ a ++ ") (" ++ b ++ ") : Set ℝ)"
  if t.kind == "TT" then
    discard adv
    let name := unescape t.val
    if ← atK "SYM" "(" then return ← appArgs name
    return "(" ++ name ++ ")"
  if t.kind == "RAW" then
    discard adv
    return "(" ++ unescape t.val ++ ")"
  if t.kind == "TEXT" && (t.val == "true" || t.val == "false") then
    discard adv
    return if t.val == "true" then "True" else "False"
  if t.kind == "BB" || t.kind == "RM" then return ← type_
  throw s!"cannot read '{t.val}' here"

partial def bracedTerm : P String := do
  expect "SYM" "{"
  let x ← term
  expect "SYM" "}"
  return x

partial def sumP : P String := do
  expect "MACRO" "\\sum"
  expect "SYM" "_"
  expect "SYM" "{"
  let v ← var
  if ← atK "MACRO" "\\in" then
    discard adv
    let s ← term
    expect "SYM" "}"
    let body ← mul
    return "(∑ " ++ v ++ " ∈ (" ++ s ++ "), (" ++ body ++ "))"
  expect "SYM" "="
  expect "NUM" "0"
  expect "SYM" "}"
  expect "SYM" "^"
  expect "SYM" "{"
  -- the top: k (range (k + 1)), or k - 1 (range k)
  let start ← get
  let mut depth := 0
  while !(depth == 0 && (← atK "SYM" "}")) do
    let tk ← adv
    if tk == ⟨"SYM", "{"⟩ || tk.kind == "LP" || tk.kind == "BLP" || tk.kind == "LFLOOR" then
      depth := depth + 1
    else if tk == ⟨"SYM", "}"⟩ || tk.kind == "RP" || tk.kind == "BRP" || tk.kind == "RFLOOR" then
      depth := depth - 1
  let stop ← get
  expect "SYM" "}"
  let top := (← read).extract start stop
  let n ←
    if top.size ≥ 3 && top[top.size - 2]! == ⟨"SYM", "-"⟩ && top[top.size - 1]! == ⟨"NUM", "1"⟩ then
      subTerm (top.extract 0 (top.size - 2))
    else do
      pure ("(" ++ (← subTerm top) ++ ") + 1")
  let body ← mul
  return "(∑ " ++ v ++ " ∈ Finset.range (" ++ n ++ "), (" ++ body ++ "))"

partial def subTerm (toks : Array Tok) : P String := do
  match ((do let x ← term; done; pure x : P String).run toks).run 0 with
  | .ok (x, _) => return x
  | .error e => throw e

partial def setP : P String := do
  expect "LBRACE"
  let save ← get
  try
    let v ← var
    expect "MACRO" "\\in"
    let ty ← type_
    expect "SYM" ":"
    let p ← stmt
    expect "RBRACE"
    return lb ++ v ++ " : " ++ ty ++ " | " ++ p ++ rb
  catch _ => pure ()
  set save
  let mut items := #[← term]
  while ← atK "SYM" "," do
    discard adv
    items := items.push (← term)
  expect "RBRACE"
  return lb ++ ", ".intercalate (items.toList.map fun x => "(" ++ x ++ ")") ++ rb

partial def type_ : P String := do
  let a ← typeAtom
  if ← atK "MACRO" "\\to" then
    discard adv
    return "(" ++ a ++ " → " ++ (← type_) ++ ")"
  return a

partial def typeAtom : P String := do
  let t ← peekAt
  if t.kind == "BB" then
    discard adv
    match bbR.lookup t.val with
    | some b => return b
    | none => throw s!"unknown number system {t.val}"
  if t.kind == "RM" && t.val == "Prop" then
    discard adv
    return "Prop"
  if t.kind == "LP" then
    discard adv
    let x ← type_
    expect "RP"
    return "(" ++ x ++ ")"
  if t.kind == "TT" then
    discard adv
    let name := unescape t.val
    if ← atK "SYM" "(" then return ← appArgs name
    return name
  if t.kind == "RAW" then
    discard adv
    return "(" ++ unescape t.val ++ ")"
  var

end

def runP {α} (p : P α) (latex : String) : Except String α := do
  let toks ← tokenize latex.toList
  let (x, _) ← ((do let x ← p; done; pure x : P α).run toks).run 0
  return x

/-- The Lean statement a paper form says. -/
def readStatement (latex : String) : Except String String := runP stmt latex
def readType (latex : String) : Except String String := runP type_ latex
def readVar (latex : String) : Except String String := runP var latex

end Lean2Tex.Read

/-! ## The check: is the read-back the same statement? (Lean decides) -/

namespace Lean2Tex

open Lean Meta Elab Command Term

/-- Elaborate Lean source as a type; errors are errors, never `sorry`. -/
def elabSource (src : String) : TermElabM Expr := do
  match Parser.runParserCategory (← getEnv) `term src with
  | .error e => throwError "Lean could not parse the read-back: {e}"
  | .ok stx =>
    -- Errors Lean logs while elaborating the read-back (some are logged, not thrown,
    -- such as a missing instance) mean it did not elaborate. They are about lean2tex's
    -- read-back, not the user's file, so they are kept out of the file's messages.
    let saved := (← getThe Core.State).messages
    modifyThe Core.State fun s => { s with messages := {} }
    try
      let r ← withoutErrToSorry <| Term.withSynthesize <| Term.elabType stx
      let r ← instantiateMVars r
      if (← getThe Core.State).messages.hasErrors || r.hasSyntheticSorry || r.hasSorry then
        throwError "the read-back did not elaborate"
      return r
    finally
      modifyThe Core.State fun s => { s with messages := saved }

/-- `none` when Lean accepts `src` as the same statement as `orig`, else why not. -/
def checkSame (orig : Expr) (src : String) : TermElabM (Option String) := do
  tryCatchRuntimeEx (do
    let r ← elabSource src
    if ← withNewMCtxDepth (allowLevelAssignments := true) (isDefEq orig r) then return none
    return some "Lean says the read-back is not the same statement")
    (fun e => return some (← e.toMessageData.toString))

/-- `none` when every instance of `src` (`∀ xs, lhs ↔ rhs` or `lhs = rhs`) holds by `rfl`. -/
def checkRfl (src : String) : TermElabM (Option String) := do
  tryCatchRuntimeEx (do
    let r ← elabSource src
    let ok ← forallTelescope r fun _ b => do
      if b.isAppOfArity ``Iff 2 || b.isAppOfArity ``Eq 3 then
        isDefEq b.appFn!.appArg! b.appArg!
      else pure false
    return if ok then none else some "Lean says the unfolded body is not the definition")
    (fun e => return some (← e.toMessageData.toString))

/-! ## Lean's own help with steps 4 and 7

Nothing here changes the ✓. A kept name gets Mathlib's own description (its doc string,
which Lean does not check). The probe and the comparison only report what Lean proved;
when Lean proves nothing, that is "nothing found", never "fine". -/

/-- Mathlib's description of a kept name: its doc string's first paragraph. -/
def nameDoc (c : Name) : CoreM (Option String) := do
  let some d ← findDocString? (← getEnv) c | return none
  let para := ((d.trimAscii.toString.splitOn "\n\n").headD "").replace "\n" " "
  let para := para.trimAscii.toString
  if para.isEmpty then return none
  return some (if para.length > 320 then (para.take 317).toString ++ "…" else para)

/-- A kept name's own Lean definition, when it is a short one (`Summable f := ∃ a, HasSum f a`):
Lean's text, not a translation. -/
def nameDef (c : Name) : MetaM (Option String) := do
  try
    let some (.defnInfo d) := (← getEnv).find? c | return none
    let body ← lambdaTelescope d.value fun _ b => do pure (toString (← ppExpr b))
    let sig := toString (← PrettyPrinter.ppSignature c).fmt
    -- drop the universe list after the name: `Set.Infinite.{u} {α : Type u}` → `Set.Infinite {α : Type u}`
    let pre := c.toString ++ ".{"
    let rest := ((sig.drop pre.length).toString.dropWhile (· != '}')).toString
    let sig := if sig.startsWith pre then c.toString ++ (rest.drop 1).toString else sig
    let s := sig ++ " := " ++ body
    if s.length ≤ 180 && !s.contains '\n' then return some s else return none
  catch _ => return none

/-- Run tactic `tac` on a new goal `goal` within a small time budget. True if it closes the
goal with no error and no `sorry`. Nothing it does is kept. -/
def tryTactic (goal : Expr) (tac : String) (budget : Nat := 4000) : TermElabM Bool := do
  let .ok stx := Parser.runParserCategory (← getEnv) `tactic tac
    | throwError "lean2tex: bad tactic {tac}"   -- a bug in lean2tex, not in your file
  let saved ← saveState
  let msgs := (← getThe Core.State).messages
  let trees ← getInfoTrees
  modifyThe Core.State fun st => { st with messages := {} }
  -- no linting of lean2tex's own trial tactics, and nothing of them left in the file's info
  let o0 ← getOptions
  let o1 := o0.setBool `linter.all false
  let o2 := o1.setBool `linter.unusedSimpArgs false
  let o3 := o2.setBool `linter.unnecessarySeqFocus false
  let opts := o3.setBool `linter.unusedTactic false
  let hb := budget * 1000
  let ok ← tryCatchRuntimeEx
    (withOptions (fun _ => opts) <|
      withTheReader Core.Context (fun c => { c with maxHeartbeats := hb }) <|
      withCurrHeartbeats do
        let m ← mkFreshExprMVar goal
        let rest ← withoutErrToSorry <| Tactic.run m.mvarId! (Tactic.evalTactic stx)
        let v ← instantiateMVars m
        pure (rest.isEmpty && !v.hasSorry && !v.hasSyntheticSorry &&
          !(← getThe Core.State).messages.hasErrors))
    (fun _ => pure false)
  saved.restore
  modifyThe Core.State fun st => { st with messages := msgs }
  modifyInfoState fun st => { st with trees := trees }
  return ok

/-- The first tactic of `tacs` that closes `goal`, if any. -/
def firstTactic (goal : Expr) (tacs : List String) (budget : Nat := 4000) :
    TermElabM (Option String) := do
  for t in tacs do
    if ← tryTactic goal t budget then return some t
  return none

/-- Rules of logic and notation only: no mathematics. -/
def logicLemmas : String :=
  "and_imp, imp_and, forall_and, exists_prop, exists_and_left, exists_and_right, " ++
  "not_forall, not_exists, not_not, not_and, not_or, or_imp, forall_exists_index, " ++
  "and_assoc, or_assoc, ne_eq, ge_iff_le, gt_iff_lt, iff_self, implies_true, and_true, " ++
  "true_and, forall_const, Set.ext_iff, Set.mem_ofPred_eq, Set.mem_singleton_iff, " ++
  "Set.subset_def, Set.mem_Icc, Set.mem_Ico, Set.mem_Ioc, Set.mem_Ioo, Set.mem_Ici, " ++
  "Set.mem_Iic, Set.mem_Ioi, Set.mem_Iio"

/-- Tactics that use logic only (no arithmetic, no Mathlib theorems). -/
def logicTactics : List String :=
  ["exact Iff.rfl", "exact id", "tauto", "(simp only [" ++ logicLemmas ++ "]) <;> done",
   "(simp only [" ++ logicLemmas ++ "] at *) <;> tauto",
   "(intro h; (simp only [" ++ logicLemmas ++ "] at *) <;> tauto)"]

/-- Quick automatic proofs: if one proves the statement, it may say less than you meant. -/
def probeTactics : List String := ["decide", "norm_num", "simp", "omega", "positivity", "aesop"]

/-- Quick automatic proofs that the conditions can never all hold. -/
def neverTactics : List String :=
  ["(intros; omega)", "(intros; simp_all)", "(intros; linarith)", "(intros; norm_num at *)",
   "(intros; aesop)"]

/-- `∀ xs, h₁ → … → False` from a statement with conditions `hᵢ`; none without conditions. -/
def conditionsGoal (t : Expr) : MetaM (Option Expr) :=
  forallTelescope t fun xs _ => do
    let mut any := false
    for x in xs do
      if ← isProp (← inferType x) then any := true
    if !any then return none
    return some (← mkForallFVars xs (mkConst ``False))

structure Result where
  name : String
  print : String
  paper : String
  readback : Option String
  why : Option String           -- none = verified
  defs : Array (String × Option String × Option String × Option String)  -- paper, readback, why, comment
  words : Array String
  casts : Array String
  numTypes : Array String := #[]
  junk : Array String
  raw : Array String
  reading : Array String := #[]  -- notes on how a reader may over-read the statement
  comment : Option String := none  -- the theorem's doc comment: what it is meant to say (unchecked)
  axioms : Option (Array Name) := none  -- what the proof rests on, as `#print axioms` says
  names : Array (Name × Option String) := #[]  -- kept names, with Mathlib's description
  nameDefs : Array (Name × String) := #[]       -- and their short Lean definitions
  provedBy : Option String := none   -- a quick tactic that proves the statement by itself
  neverBy : Option String := none    -- a quick tactic that shows the conditions never hold
  probed : Bool := false
  undeclared : Array (String × String) := #[]  -- variables the file never declares: name, type (TeX)

def verified (r : Result) : Bool := r.why.isNone && r.defs.all (·.2.2.1.isNone)

/-- `x = c` (`x` one of `vars`, `c` closed), several joined by "or" / "and": the variables. -/
partial def valueVars (vars : Array FVarId) (closed : Expr → Bool) (e : Expr) :
    Option (Array FVarId) :=
  if e.isAppOfArity ``Or 2 || e.isAppOfArity ``And 2 then do
    let a ← valueVars vars closed e.appFn!.appArg!
    let b ← valueVars vars closed e.appArg!
    pure (a ++ b.filter (!a.contains ·))
  else if e.isAppOfArity ``Eq 3 then
    let l := e.appFn!.appArg!
    let r := e.appArg!
    if l.isFVar && vars.contains l.fvarId! && closed r then some #[l.fvarId!]
    else if r.isFVar && vars.contains r.fvarId! && closed l then some #[r.fvarId!]
    else none
  else none

/-- Notes on statement shapes that readers predictably over-read. Fixed rules on the
shape of the statement, so they are warnings to read carefully, not claims Lean checked. -/
def readingNotes (type : Expr) : MetaM (Array String) :=
  forallTelescope type fun xs body => do
    let mut vars : Array FVarId := #[]
    let mut hyps := 0
    for x in xs do
      if ← isProp (← inferType x) then hyps := hyps + 1 else vars := vars.push x.fvarId!
    if hyps == 0 then return #[]
    -- `x = c`, with `x` a variable of the statement and `c` mentioning none of them;
    -- several joined by "or" / "and"
    let closed (e : Expr) : Bool := !e.hasAnyFVar (fun f => xs.any (·.fvarId! == f))
    let some vs := valueVars vars closed body | return #[]
    let names ← vs.mapM fun v => do pure (Print.varTeX (← v.getDecl).userName)
    let vtex := "$" ++ ", ".intercalate names.toList ++ "$"
    return #["Possible values only. This says that when the conditions after “if” hold, " ++
      vtex ++ " can only be as stated. It does not say the stated values satisfy the conditions: " ++
      "that is a separate fact, and if nothing satisfies them the statement is true anyway. " ++
      "Example: “if $\\sqrt{x} = -1$, then $x = 1$” is true (squaring gives it), " ++
      "yet $x = 1$ is not a solution, since $\\sqrt{1} = 1$. To say the values are exactly the " ++
      "solutions, a statement uses $\\iff$ or a set: $\\{x : \\ldots\\} = \\{\\ldots\\}$."]

/-! ## Statements of the form "if x satisfies these conditions, then x is one of these values"

`∀ x, h₁ → … → hₖ → x = c₁ ∨ … ∨ x = cₘ` reads, as a sentence, like an answer: "the solutions are
c₁, …, cₘ". It says less: only that every solution is among them. So lean2tex writes it as the set
inclusion it is, `{x : h₁ and … and hₖ} ⊆ {c₁, …, cₘ}`, which a reader does not over-read, and which
looks different from `= {c₁, …, cₘ}`. Lean proves the two forms are the same statement (by unfolding
the set notation, and `and_imp`). -/

partial def eqValues (x : Expr) (closed : Expr → Bool) (e : Expr) : Option (Array Expr) :=
  if e.isAppOfArity ``Or 2 then do
    let a ← eqValues x closed e.appFn!.appArg!
    let b ← eqValues x closed e.appArg!
    pure (a ++ b)
  else if e.isAppOfArity ``Eq 3 && e.appFn!.appArg! == x && closed e.appArg! then
    some #[e.appArg!]
  else none

/-- The solution-set form of a statement, when it has that shape. -/
def solutionSet? (t : Expr) : MetaM (Option Expr) :=
  forallTelescope t fun xs body => do
    if xs.size < 2 then return none
    let x := xs[0]!
    if ← isProp (← inferType x) then return none
    let hs := xs.extract 1 xs.size
    let isH (f : FVarId) : Bool := hs.any (·.fvarId! == f)
    let mut hts := #[]
    for h in hs do
      let ht ← inferType h
      if !(← isProp ht) || ht.hasAnyFVar isH then return none
      hts := hts.push ht
    if body.hasAnyFVar isH then return none
    let closed (e : Expr) : Bool := !e.hasAnyFVar (fun f => xs.any (·.fvarId! == f))
    let some cs := eqValues x closed body | return none
    let T ← inferType x
    let conj := hts.pop.foldr (fun a b => mkAnd a b) hts.back!
    let A ← mkAppM ``Set.ofPred #[← mkLambdaFVars #[x] conj]
    let ST ← mkAppM ``Set #[T]
    let mut B ← mkAppOptM ``Singleton.singleton #[T, ST, none, cs.back!]
    for c in cs.pop.reverse do
      B ← mkAppOptM ``Insert.insert #[T, ST, none, c, B]
    -- Mathlib's `⊆` on sets is its `≤` (`Set.instLE`)
    let _ := ST
    return some (← mkAppM ``LE.le #[A, B])

/-- Rewrites that change notation only (the set-builder and set-literal membership, a curried
"if A, then if B" against "if A and B", and lean2tex's paper operations). -/
def notationTactic : String :=
  "(simp only [Set.subset_def, Set.mem_ofPred_eq, Set.mem_singleton_iff, Set.mem_insert_iff, " ++
  "and_imp, Lean2Tex.Paper.sub, Lean2Tex.Paper.nsub, Lean2Tex.Paper.div, Lean2Tex.Paper.ndiv, " ++
  "Lean2Tex.Paper.idiv]) <;> exact Iff.rfl"

def solutionSetNote : String :=
  "Read ⊆ as written: every solution of the conditions is among the values on the right. " ++
  "It does not say each value is a solution: “=” would say that too."

/-- Step 5 in words: which type the numbers are in, the largest pieces first (at most four). -/
def numberNotes (nums : Array (String × String)) : Array String := Id.run do
  let mut types : Array String := #[]
  for (t, _) in nums do if !types.contains t then types := types.push t
  let mut out := #[]
  for t in types do
    let terms := (nums.filter (·.1 == t)).map (·.2)
    -- keep only the largest pieces: drop a term that is part of another one
    let big := terms.filter fun a => !terms.any fun b => b != a && (b.splitOn a).length > 1
    let big := big.qsort (fun a b => a.length > b.length)
    let shown := (big.extract 0 4).toList.map (fun x => "$" ++ x ++ "$")
    let more := if big.size > 4 then ", …" else ""
    let hint := if t == "\\mathbb{N}" then " (natural numbers: no negatives, no fractions)"
      else if t == "\\mathbb{Z}" then " (integers: no fractions)" else ""
    out := out.push ("In $" ++ t ++ "$" ++ hint ++ ": " ++ ", ".intercalate shown ++ more ++ ".")
  return out

/-- All identifiers in a piece of syntax. -/
partial def identsOf (stx : Syntax) : Array String :=
  match stx with
  | .ident _ _ v _ => #[v.eraseMacroScopes.toString]
  | .node _ _ args => args.foldl (fun acc a => acc ++ identsOf a) #[]
  | _ => #[]

/-- The names a binder declares: `(x y : T)`, `{x}`, `[inst : C]`, `⦃x⦄`: its second part. -/
def binderNames (b : Syntax) : Array String := identsOf b[1]

/-- The names declared in a theorem's own brackets, `theorem t (x y : ℕ) {f : ℕ → ℕ} : …`, and by
every `∀` binder in its statement (`∀ {n : ℕ}, …` makes a hidden variable too), from its source text.
`none` if the text cannot be read. -/
partial def bracketNames (text : String) : CoreM (Option (Array String)) := do
  let env ← getEnv
  let parse (t : String) := Parser.runParserCategory env `command t
  let stx ← match parse text with
    | .ok s => pure (some s)
    | .error _ => match parse (text ++ " := sorry") with
      | .ok s => pure (some s)
      | .error _ => pure none
  let some stx := stx | return none
  let some sig := stx.find? (·.isOfKind ``Lean.Parser.Command.declSig) | return none
  let own := sig[0].getArgs.foldl (fun acc b => acc ++ binderNames b) #[]
  -- `∀ x y, …`, `∀ (x : T) {y}, …`: plain names and bracketed binders
  let rec foralls (s : Syntax) : Array String :=
    let here := if s.isOfKind ``Lean.Parser.Term.forall then
        s[1].getArgs.foldl (fun acc b => acc ++ (if b.isIdent then identsOf b else binderNames b)) #[]
      else #[]
    s.getArgs.foldl (fun acc a => acc ++ foralls a) here
  return some (own ++ foralls sig[1])

/-- The names a `variable` command declares (its binders only, not names bound inside their
types, as `x` in `variable (hf : ∀ x, f x ≤ x + 1)`). `none` if it cannot be read. -/
def variableNames (text : String) : CoreM (Option (Array String)) := do
  match Parser.runParserCategory (← getEnv) `command text with
  | .ok stx =>
    if stx.isOfKind ``Lean.Parser.Command.variable then
      -- `variable` (its binders, the command's last part)
      return some (stx.getArgs.back!.getArgs.foldl (fun acc b => acc ++ binderNames b) #[])
    else return none
  | .error _ => return none

/-- The variables a statement uses that the file never declares. Lean adds each by itself
("auto-bound") and guesses its type. That can be right (the file has no `variable` line for it),
or a sign that a `variable` line was not copied with the theorem: only the reader can tell.
Found as the statement's leading hidden (`{}`) variables that neither the theorem's own brackets
nor any `variable` line of the file names. Only for theorems in this file. -/
def undeclared (n : Name) : TermElabM (Array (String × String)) := do
  let env ← getEnv
  if (env.getModuleIdxFor? n).isSome then return #[]
  let some rg ← findDeclarationRanges? n | return #[]
  let fm ← getFileMap
  let text := String.Pos.Raw.extract fm.source (fm.ofPosition rg.range.pos) (fm.ofPosition rg.range.endPos)
  let some own ← bracketNames text | return #[]
  -- the names each `variable` command of the file declares (it may run over several lines);
  -- if one cannot be read, every word on it counts, so the note errs towards silence
  let isWordChar (c : Char) : Bool := c.isAlphanum || c == '_' || c == '\'' || c == '.' ||
    (c.val ≥ 0x370 && c.val < 0x2000) || (c.val ≥ 0x2080 && c.val ≤ 0x209C)
  let mut vars : Array String := #[]
  let mut cmds : Array String := #[]
  for line in fm.source.splitOn "\n" do
    let t := line.trimAscii.toString
    if t.startsWith "variable" then cmds := cmds.push line
    else if (line.startsWith " " || line.startsWith "\t") && !t.isEmpty &&
        !cmds.isEmpty && !cmds.back!.isEmpty then
      cmds := cmds.set! (cmds.size - 1) (cmds.back! ++ "\n" ++ line)
    else cmds := cmds.push ""
  for c in cmds do
    if c.isEmpty then continue
    match ← variableNames c with
    | some ns => vars := vars ++ ns
    | none => vars := vars ++ ((c.split (fun ch => !isWordChar ch)).toList.map (·.toString)).toArray
  let ci ← getConstInfo n
  forallTelescope ci.type fun xs _ => do
    let mut out := #[]
    for x in xs do
      let d ← x.fvarId!.getDecl
      unless d.binderInfo.isImplicit do continue
      if d.userName.hasMacroScopes then continue
      let u := d.userName.toString
      if own.contains u || vars.contains u then continue
      let t := d.type.consumeMData
      let ty ← if t.isSort && !t.isProp then pure "TYPE" else (do
        let (s, _) ← (Print.typeTeX t).run {}
        pure s)
      out := out.push (Print.varTeX d.userName, ty)
    return out

/-- Print, read back, check: one theorem. -/
def runOne (n : Name) (latexOverride : Option String := none)
    (defBodyOverride : Option String := none) : TermElabM Result := do
  let ci ← getConstInfo n
  let print := toString (← PrettyPrinter.ppSignature n).fmt
  let solSet ← if latexOverride.isSome then pure none else solutionSet? ci.type
  let (r, st) ← (Print.render (solSet.getD ci.type)).run {}
  -- a sentence starts with a capital: "For every …", "If …", "There is …"
  let cap (t : String) : String :=
    if t.startsWith "\\text{" then "\\text{" ++ (t.drop 6).toString.capitalize else t
  let paper := latexOverride.getD (cap r.s)
  -- unfold the definitions made in this file (they may name more of them)
  let mut st := st
  let mut defs := #[]
  let mut i := 0
  while i < st.defs.size do
    let d := st.defs[i]!
    let (j, st') ← (Print.defForm d).run st
    st := st'
    i := i + 1
    defs := defs.push (d, j)
  let orig ← inferType (← mkConstWithFreshMVarLevels n)
  let (readback, why) ← match Read.readStatement paper with
    | .error e => pure (none, some ("the reader could not read it: " ++ e))
    | .ok src => do
      let w ← checkSame orig src
      if w.isNone then pure (some src, w) else
      -- the same statement up to notation only (e.g. the solution-set form)
      let ok ← tryCatchRuntimeEx (do
          let rb ← elabSource src
          tryTactic (mkIff (← instantiateMVars orig) rb) notationTactic)
        (fun _ => pure false)
      pure (some src, if ok then none else w)
  let mut dres := #[]
  for (d, j) in defs do
    let some (vs, tys, body, isP, lhsTeX, shown) := j | continue
    let body := if dres.isEmpty then defBodyOverride.getD body else body
    let args := ((vs.zip shown).filter (·.2)).map (·.1)
    let form := lhsTeX ++ (if args.isEmpty then "" else "(" ++ ", ".intercalate args.toList ++ ")") ++
      (if isP then " \\;:\\Longleftrightarrow\\; " else " := ") ++ body ++
      (if vs.isEmpty then "" else "\\qquad (" ++ ",\\ ".intercalate
        ((vs.zip tys).toList.map fun (v, t) =>
          if t == "TYPE" then v ++ "\\text{ a type}" else v ++ " \\in " ++ t) ++ ")")
    let doc ← findDocString? (← getEnv) d
    let rd : Except String String := do
      let vs' ← vs.mapM Read.readVar
      let tys' ← tys.mapM fun t => if t == "TYPE" then pure "Sort _" else Read.readType t
      let b ← Read.readStatement body
      -- every argument, hidden ones too: `@` makes them explicit
      let lhs := "@" ++ d.toString ++ String.join (vs'.toList.map (" " ++ ·))
      let binders := String.join ((vs'.zip tys').toList.map fun (v, t) => "∀ (" ++ v ++ " : " ++ t ++ "), ")
      pure (binders ++ "((" ++ lhs ++ ") " ++ (if isP then "↔" else "=") ++ " (" ++ b ++ "))")
    match rd with
    | .error e => dres := dres.push (form, none, some ("the reader could not read it: " ++ e), doc)
    | .ok src => dres := dres.push (form, some src, ← checkRfl src, doc)
  let reading ← if solSet.isSome then pure #[solutionSetNote] else readingNotes ci.type
  let comment := (← findDocString? (← getEnv) n).map (·.trimAscii.toString)
  let axioms ← collectAxioms n
  let mut names := #[]
  let mut nameDefs := #[]
  for c in st.names do
    names := names.push (c, ← nameDoc c)
    if let some d ← nameDef c then nameDefs := nameDefs.push (c, d)
  -- the probe (step 7): only for a full run, not when checking given LaTeX
  let (provedBy, neverBy, probed) ← if latexOverride.isSome then pure (none, none, false) else do
    let t ← instantiateMVars ci.type
    if t.hasLevelParam then pure (none, none, false) else
    let p ← firstTactic t probeTactics
    let v ← match ← conditionsGoal t with
      | some g => firstTactic g neverTactics
      | none => pure none
    pure (p, v, true)
  return { name := n.toString, print, paper, readback, why, defs := dres,
           words := st.words, casts := st.casts, numTypes := numberNotes st.nums,
           junk := st.junk, raw := st.raw, reading, comment,
           axioms := some axioms, names, nameDefs, provedBy, neverBy, probed,
           undeclared := ← tryCatchRuntimeEx (undeclared n) (fun _ => pure #[]) }

/-- `runOne` for one theorem of a run: each theorem gets its own time budget, and a
timeout or failure is reported as "not verified" for that theorem only. -/
def runOneSafe (n : Name) (latexOverride : Option String := none) : TermElabM Result :=
  withCurrHeartbeats <| tryCatchRuntimeEx (runOne n latexOverride) fun e => do
    let print ← try pure (toString (← PrettyPrinter.ppSignature n).fmt) catch _ => pure n.toString
    return { name := n.toString, print, paper := "", readback := none,
             why := some ("lean2tex could not handle this statement: " ++ (← e.toMessageData.toString)),
             defs := #[], words := #[], casts := #[], junk := #[], raw := #[] }

/-- Lean's three standard axioms: a proof that uses only these is an ordinary proof. -/
def standardAxioms : Array Name := #[``propext, ``Classical.choice, ``Quot.sound]

/-- What the proof rests on, in words: `#print axioms`, read for you. It is separate from the check of the maths. -/
def proofNote (axs : Array Name) : String :=
  let extra := axs.filter (fun a => !standardAxioms.contains a && a != ``sorryAx)
  let native := extra.filter fun a => (a.toString.splitOn "native_decide").length > 1
  let extra := extra.filter (!native.contains ·)
  let names := ", ".intercalate ((extra.toList.map fun a => "`" ++ a.toString ++ "`") ++
    (if native.isEmpty then [] else ["the one `native_decide` adds (it trusts Lean's compiler)"]))
  let extra := extra ++ native
  if axs.contains ``sorryAx then
    "It uses `sorry`: this file does not prove it." ++
      (if extra.isEmpty then "" else " It also uses the axioms " ++ names ++ ".")
  else if axs.isEmpty then
    "No `sorry`, and no axioms at all (`#print axioms` says the same). " ++
      "For an AI's proof, also run lake comparator: it checks the proof in a clean setting."
  else if extra.isEmpty then
    "No `sorry`, and only Lean's standard axioms (`#print axioms` says the same). " ++
      "For an AI's proof, also run lake comparator: it checks the proof in a clean setting."
  else
    "No `sorry`, but it uses axioms beyond Lean's standard three: " ++ names ++
      ". An extra axiom can assume anything, so don't count this as a proof."

/-- The line that compares a theorem with the one you meant: copy it, edit the LaTeX. -/
def compareLine (name paper : String) : String :=
  "#paper_compare " ++ name ++ " r#\"" ++ paper ++ "\"#"

/-- The only mark left: when Lean could not check the maths. Shown maths is always checked. -/
def failMark (e : String) : String :=
  "✗ Not translated: " ++ e ++ " Read this one in Lean."

/-- What the probe found, in words (step 7). -/
def probeNotes (r : Result) : Array String := Id.run do
  let mut out := #[]
  if let some t := r.neverBy then
    out := out.push ("Its conditions can never all hold: Lean showed this with `" ++ t ++
      "`. So the statement is true for free, and says nothing.")
  if let some t := r.provedBy then
    out := out.push ("Lean proved this statement by itself, with `" ++ t ++
      "`. Fine if the theorem you meant is that easy; if it is hard, this says less.")
  if r.probed && out.isEmpty then
    out := out.push ("A quick search found no free proof and no impossible conditions. " ++
      "That is not a pass: compare it with the theorem you meant.")
  return out

/-- The first sentence of a description (not cut at "i.e." or "e.g."). -/
def firstSentence (s : String) : String :=
  let t := (s.replace "i.e." "i․e․").replace "e.g." "e․g․"
  let parts := t.splitOn ". "
  let first := if parts.length > 1 then parts.head! ++ "." else t
  first.replace "․" "."

/-- Each kept name, with the first sentence of Mathlib's description. -/
def nameNotes (r : Result) : Array String :=
  r.names.map fun (c, d) =>
    match d with
    | some d => "`" ++ c.toString ++ "`: " ++ firstSentence d
    | none => "`" ++ c.toString ++ "`: no description in Mathlib; read it with `#print " ++ c.toString ++ "`."

/-- A warning for each variable the file never declares (see `undeclared`). -/
def undeclaredNotes (r : Result) : Array String :=
  r.undeclared.map fun (v, t) =>
    "Not declared: $" ++ v ++ "$: Lean added it by itself, " ++
      (if t == "TYPE" then "as a type" else "as $" ++ v ++ " \\in " ++ t ++ "$") ++
      ". Right if the file has no `variable` line for it; if it has, paste that line too."

/-- The number types worth a look: whole numbers (ℕ, ℤ). The rest is in the maths already. -/
def wholeTypes (r : Result) : Array String :=
  r.numTypes.filter fun x => x.startsWith "In $\\mathbb{N}$" || x.startsWith "In $\\mathbb{Z}$"

/-- The message: typeset where widgets work (the web editor, VS Code), plain text elsewhere.
The same design as the page: what it Says (shown only when Lean checked it), then a short list of what only you
can check. A comment is not shown: nobody can tell from it what was meant. -/
def message (r : Result) : CoreM MessageData := do
  let code (lang tex : String) : String := "\n```" ++ lang ++ "\n" ++ tex ++ "\n```\n"
  let mut md := "### " ++ r.name ++ "\n"
  let mut alt := r.name ++ ": " ++ (match r.why with | none => "✓ Lean-checked" | some e => "✗ LaTeX NOT verified: " ++ e)
  if let some c := r.comment then
    alt := alt ++ "\n  original statement (its comment): " ++ c.replace "\n" " "
  match r.why with
  | none => md := md ++ "\n**Says**\n\n$$" ++ r.paper ++ "$$\n" ++ code "latex" r.paper
  | some e => md := md ++ "\n**Says:** " ++ failMark e ++ "\n"
  alt := alt ++ "\n  paper form: " ++ r.paper
  for (form, _, why, _) in r.defs do
    match why with
    | none => md := md ++ "\n**where**\n\n$$" ++ form ++ "$$\n" ++ code "latex" form
    | some e => md := md ++ "\n**where:** " ++ failMark e ++ "\n"
    alt := alt ++ "\n  where: " ++ (match why with | none => "✓ Lean-checked" | some e => "✗ " ++ e) ++ "\n    " ++ form
  -- what only you can check: just what there is
  let found := r.neverBy.isSome || r.provedBy.isSome
  let mut items : Array String := #[]
  items := items ++ undeclaredNotes r ++ r.reading ++ nameNotes r ++ wholeTypes r ++ r.casts.map ("Conversion: " ++ ·) ++ r.junk ++
    r.raw.map (fun x => "**Not translated:** " ++ x ++ " (read it in Lean)")
  if r.probed then
    items := items.push (if found then "**Quick probe:** " ++ " ".intercalate (probeNotes r).toList
      else "Quick probe: found no free proof (not a pass).")
  md := md ++ "\n**⚠ Same theorem? Only you can tell. Check:**\n\n" ++ String.join (items.toList.map ("- " ++ · ++ "\n"))
  if r.why.isNone && !r.paper.isEmpty then
    let line := compareLine r.name r.paper
    md := md ++ "- Compare: copy this line to the end of the file and edit the LaTeX into the theorem " ++
      "you meant. Lean says whether they are the same.\n" ++ code "lean" line
    alt := alt ++ "\n  compare: " ++ line
  for (key, xs) in [("not declared (step 1)", undeclaredNotes r), ("name (step 4)", nameNotes r), ("types (step 5)", r.numTypes),
      ("conversion (step 5)", r.casts), ("junk value (step 6)", r.junk),
      ("how to read it (step 7)", r.reading), ("probe (step 7)", probeNotes r), ("NOT TRANSLATED", r.raw)] do
    for x in xs do alt := alt ++ "\n  " ++ key ++ ": " ++ x
  if let some axs := r.axioms then
    let p := if axs.contains ``sorryAx then "uses `sorry`, not proved." else proofNote axs
    md := md ++ "\nProof: " ++ p ++ "\n"
    alt := alt ++ "\n  proof: " ++ proofNote axs
  if let some rb := r.readback then alt := alt ++ "\n  read back: " ++ rb
  MessageData.ofComponent ProofWidgets.MarkdownDisplay { contents := md } alt

/-- The theorems declared in this file, in order. -/
def localTheorems : CommandElabM (Array Name) := do
  let env ← getEnv
  let mut out : Array (Nat × Name) := #[]
  for (n, ci) in env.constants.map₂.toList do
    if n.isInternal || n.isInternalDetail then continue
    unless ci matches .thmInfo _ do continue
    -- a statement Lean could not elaborate (its error is already reported)
    if ci.type.hasSorry then continue
    -- lean2tex's own code (it shares the file in the web editor), and the lemmas
    -- Lean writes by itself for structures and definitions
    if (`Lean2Tex).isPrefixOf n then continue
    if let .str _ last := n then
      if ["inj", "injEq", "sizeOf_spec", "eq_def", "ext", "ext_iff"].contains last ||
          last.startsWith "eq_" then continue
    let line := match ← findDeclarationRanges? n with
      | some r => r.range.pos.line
      | none => 0
    out := out.push (line, n)
  return (out.qsort (fun a b => a.1 < b.1)).map (·.2)

/-- `#paper name`: the paper form of a theorem, checked by Lean.
`#paper` alone: every theorem in this file. -/
syntax (name := paperCmd) "#paper" (ppSpace ident)? : command

@[command_elab paperCmd] def elabPaper : CommandElab := fun stx => do
  let names ← match stx[1].getOptional? with
    | some id => liftTermElabM do pure #[← realizeGlobalConstNoOverloadWithInfo id]
    | none => localTheorems
  if names.isEmpty then logWarning "no theorem in this file"
  for n in names do
    let msg ← liftTermElabM do message (← runOneSafe n)
    logInfo msg

/-- The result as JSON, for programs and coding agents. -/
def resultJson (r : Result) : Json :=
  let opt (o : Option String) : Json := match o with | some s => toJson s | none => Json.null
  Json.mkObj [
    ("name", toJson r.name),
    ("lean", toJson r.print),
    ("latex", toJson r.paper),
    ("verified", toJson (verified r)),
    ("why_not_verified", opt r.why),
    ("lean_read_back", opt r.readback),
    ("definitions", Json.arr (r.defs.map fun (form, rb, why, doc) => Json.mkObj [
      ("latex", toJson form), ("verified", toJson why.isNone), ("why_not_verified", opt why),
      ("lean_read_back", opt rb), ("comment", opt doc)])),
    ("words_to_check", toJson (nameNotes r)),
    ("not_declared", toJson (undeclaredNotes r)),
    ("number_types", toJson r.numTypes),
    ("hidden_conversions", toJson r.casts),
    ("junk_values", toJson r.junk),
    ("reading_notes", toJson r.reading),
    ("comment", match r.comment with | some c => toJson c | none => Json.null),
    ("not_translated", toJson r.raw),
    ("names", Json.arr (r.names.map fun (c, d) => Json.mkObj [("name", toJson c.toString),
      ("mathlib_description", match d with | some d => toJson d | none => Json.null),
      ("lean_definition", match r.nameDefs.find? (·.1 == c) with
        | some (_, v) => toJson v | none => Json.null),
      ("docs", toJson ("https://leanprover-community.github.io/mathlib4_docs/find/?pattern=" ++
        c.toString ++ "#doc"))])),
    ("probe", if !r.probed then Json.null else Json.mkObj [
      ("proved_by", match r.provedBy with | some t => toJson t | none => Json.null),
      ("conditions_never_hold_by", match r.neverBy with | some t => toJson t | none => Json.null),
      ("notes", toJson (probeNotes r))]),
    ("compare_line", if r.paper.isEmpty then Json.null else toJson (compareLine r.name r.paper)),
    ("proof", match r.axioms with
      | some axs => Json.mkObj [("uses_sorry", toJson (axs.contains ``sorryAx)),
          ("axioms", toJson (axs.map (·.toString))), ("note", toJson (proofNote axs))]
      | none => Json.null)]

/-- `#paper_json name` / `#paper_json`: like `#paper`, but each result is one line
`LEAN2TEX_JSON {…}` in plain text, for programs and coding agents (see `scripts/lean2tex`). -/
syntax (name := paperJsonCmd) "#paper_json" (ppSpace ident)? : command

@[command_elab paperJsonCmd] def elabPaperJson : CommandElab := fun stx => do
  let names ← match stx[1].getOptional? with
    | some id => liftTermElabM do pure #[← realizeGlobalConstNoOverloadWithInfo id]
    | none => localTheorems
  for n in names do
    let j ← liftTermElabM do pure (resultJson (← runOneSafe n))
    logInfo m!"LEAN2TEX_JSON {j.compress}"

/-- `#paper_export`: every theorem's result as one JSON block, to copy into the
translator page (https://yanghangai.github.io/lean2tex/). -/
syntax (name := paperExport) "#paper_export" : command

@[command_elab paperExport] def elabPaperExport : CommandElab := fun _ => do
  let names ← localTheorems
  let mut js := #[]
  for n in names do
    js := js.push (← liftTermElabM do pure (resultJson (← runOneSafe n)))
  let j := (Json.mkObj [("lean2tex", Json.num 1), ("theorems", Json.arr js)]).compress
  let md := "**For the lean2tex page:** triple-click the block below to select all of it, copy it, " ++
    "and paste it into the box above the editor.\n\n```\n" ++ j ++ "\n```\n"
  logInfo (← liftCoreM <| MessageData.ofComponent ProofWidgets.MarkdownDisplay
    { contents := md } ("lean2tex export:\n" ++ j))

/-- `#paper_check_json name "latex"`: does this LaTeX (written by anyone: a person,
an AI) say exactly the statement of `name`? Same JSON as `#paper_json`, for the given LaTeX. -/
syntax (name := paperCheckJson) "#paper_check_json " ident str : command

@[command_elab paperCheckJson] def elabPaperCheckJson : CommandElab := fun stx => do
  let n ← liftTermElabM do realizeGlobalConstNoOverloadWithInfo stx[1]
  let some latex := stx[2].isStrLit? | throwError "expected a string"
  let j ← liftTermElabM do pure (resultJson (← runOneSafe n (some latex)))
  logInfo m!"LEAN2TEX_JSON {j.compress}"

/-! ## Compare with the theorem you meant (step 7)

`#paper_compare name r#"latex"#`: you write the theorem you meant as a paper form (start
from the one `#paper` shows and edit it). The same reader turns it into Lean, and Lean
compares it with `name`'s statement: the same statement; the same up to logic (proved
equivalent by rules of logic and notation only, no mathematics); weaker or stronger (one
implies the other by logic alone); or different (Lean found no link by logic alone). -/

structure Comparison where
  name : String
  yours : String
  theirs : String
  result : String   -- same | same_by_logic | weaker | stronger | different | unreadable
  readback : Option String := none
  why : Option String := none
  by_ : Option String := none

/-- The paper form `#paper` shows for `n`. -/
def paperOf (n : Name) : TermElabM String := do
  let ci ← getConstInfo n
  let (r, _) ← (Print.render ci.type).run {}
  let t := r.s
  return if t.startsWith "\\text{" then "\\text{" ++ (t.drop 6).toString.capitalize else t

def compareOne (n : Name) (latex : String) : TermElabM Comparison := do
  let theirs ← tryCatchRuntimeEx (paperOf n) (fun _ => pure "")
  let base : Comparison := { name := n.toString, yours := latex, theirs, result := "unreadable" }
  match Read.readStatement latex with
  | .error e => return { base with why := some ("the reader could not read it: " ++ e) }
  | .ok src =>
  let meant? ← tryCatchRuntimeEx (Except.ok <$> elabSource src)
    (fun e => do return .error (← e.toMessageData.toString))
  match meant? with
  | .error e => return { base with readback := some src, why := some e }
  | .ok meant =>
  let base := { base with readback := some src }
  let orig ← instantiateMVars (← inferType (← mkConstWithFreshMVarLevels n))
  if ← withNewMCtxDepth (allowLevelAssignments := true) (isDefEq orig meant) then
    return { base with result := "same" }
  if let some t ← firstTactic (mkIff orig meant) logicTactics then
    return { base with result := "same_by_logic", by_ := some t }
  -- yours ⇒ the file's: the file's says less (weaker)
  if let some t ← firstTactic (← mkArrow meant orig) logicTactics then
    return { base with result := "weaker", by_ := some t }
  if let some t ← firstTactic (← mkArrow orig meant) logicTactics then
    return { base with result := "stronger", by_ := some t }
  return { base with result := "different" }

def comparisonVerdict (c : Comparison) : String :=
  match c.result with
  | "same" => "✓ The same statement: Lean checked that yours says exactly what the file's says."
  | "same_by_logic" => "✓ The same, up to logic: Lean proved them equivalent by rules of logic " ++
      "and notation alone (no mathematics), with `" ++ c.by_.getD "" ++ "`."
  | "weaker" => "✗ The file's statement is weaker than yours: yours implies it by logic alone, " ++
      "but Lean found no way back. A proof of the file's statement is not a proof of yours."
  | "stronger" => "The file's statement is stronger than yours: it implies yours by logic alone, " ++
      "but Lean found no way back. If it is proved, so is yours; check it is not false."
  | "different" => "✗ Lean could not show they are the same by logic alone. They differ, or " ++
      "differ only by mathematics it did not try. Find where: compare them part by part."
  | _ => "✗ Lean could not read yours: " ++ c.why.getD "" ++
      ". Write it with the symbols the paper forms use."

def comparisonJson (c : Comparison) : Json :=
  let opt (o : Option String) : Json := match o with | some s => toJson s | none => Json.null
  Json.mkObj [("name", toJson c.name), ("yours", toJson c.yours), ("files", toJson c.theirs),
    ("result", toJson c.result), ("verdict", toJson (comparisonVerdict c)),
    ("by", opt c.by_), ("your_read_back", opt c.readback), ("why", opt c.why)]

def comparisonMessage (c : Comparison) : CoreM MessageData :=
  let md := "### Compare " ++ c.name ++ " with the theorem you meant\n\n" ++
    "*Yours:*\n\n$$" ++ c.yours ++ "$$\n\n*The file's:*\n\n$$" ++ c.theirs ++ "$$\n\n" ++
    "**" ++ comparisonVerdict c ++ "**\n"
  let alt := "compare " ++ c.name ++ ": " ++ comparisonVerdict c ++ "\n  yours: " ++ c.yours ++
    "\n  the file's: " ++ c.theirs
  MessageData.ofComponent ProofWidgets.MarkdownDisplay { contents := md } alt

syntax (name := paperCompare) "#paper_compare " ident str : command

@[command_elab paperCompare] def elabPaperCompare : CommandElab := fun stx => do
  let n ← liftTermElabM do realizeGlobalConstNoOverloadWithInfo stx[1]
  let some latex := stx[2].isStrLit? | throwError "expected a string"
  let c ← liftTermElabM do withCurrHeartbeats (compareOne n latex)
  logInfo (← liftCoreM (comparisonMessage c))

/-- `#paper_compare_json name "latex"`: the same, as one line `LEAN2TEX_JSON {…}`. -/
syntax (name := paperCompareJson) "#paper_compare_json " ident str : command

@[command_elab paperCompareJson] def elabPaperCompareJson : CommandElab := fun stx => do
  let n ← liftTermElabM do realizeGlobalConstNoOverloadWithInfo stx[1]
  let some latex := stx[2].isStrLit? | throwError "expected a string"
  let c ← liftTermElabM do withCurrHeartbeats (compareOne n latex)
  logInfo m!"LEAN2TEX_JSON {(comparisonJson c).compress}"

/-- `#paper_read_json "latex"`: the other way, a paper form → the Lean statement it
means, by the same fixed reader, then elaborated by Lean. -/
syntax (name := paperReadJson) "#paper_read_json " str : command

@[command_elab paperReadJson] def elabPaperReadJson : CommandElab := fun stx => do
  let some latex := stx[1].isStrLit? | throwError "expected a string"
  let j ← liftTermElabM do
    match Read.readStatement latex with
    | .error e => pure <| Json.mkObj [("latex", Json.str latex), ("ok", Json.bool false),
        ("error", Json.str ("the reader could not read it: " ++ e))]
    | .ok src =>
      try
        let e ← elabSource src
        -- show Lean's own operations, not lean2tex's safe names for them
        let e ← deltaExpand e (fun c => (`Lean2Tex.Paper).isPrefixOf c)
        let pretty := toString (← ppExpr e)
        pure <| Json.mkObj [("latex", Json.str latex), ("ok", Json.bool true),
          ("lean", Json.str pretty), ("lean_source", Json.str src)]
      catch err =>
        pure <| Json.mkObj [("latex", Json.str latex), ("ok", Json.bool false),
          ("lean_source", Json.str src), ("error", Json.str (← err.toMessageData.toString))]
  logInfo m!"LEAN2TEX_JSON {j.compress}"

/-- For testing the check: `#paper_rejects name "latex"` succeeds only if the given
(wrong) paper form for `name` is NOT verified. -/
syntax (name := paperRejects) "#paper_rejects " ident str : command

@[command_elab paperRejects] def elabPaperRejects : CommandElab := fun stx => do
  liftTermElabM do
    let n ← realizeGlobalConstNoOverloadWithInfo stx[1]
    let some latex := stx[2].isStrLit? | throwError "expected a string"
    let r ← runOne n (some latex)
    match r.why with
    | none => throwError "the check ACCEPTED a wrong paper form for {n}: {latex}"
    | some e => logInfo m!"refused, as it should be: {e}"

/-- `#paper_rejects_where name "latex"`: the same for the body of the first
definition unfolded under `name`'s paper form. -/
syntax (name := paperRejectsWhere) "#paper_rejects_where " ident str : command

@[command_elab paperRejectsWhere] def elabPaperRejectsWhere : CommandElab := fun stx => do
  liftTermElabM do
    let n ← realizeGlobalConstNoOverloadWithInfo stx[1]
    let some latex := stx[2].isStrLit? | throwError "expected a string"
    let r ← runOne n none (some latex)
    match r.defs[0]? with
    | none => throwError "{n} unfolds no definition"
    | some (_, _, none, _) => throwError "the check ACCEPTED a wrong definition body for {n}: {latex}"
    | some (_, _, some e, _) => logInfo m!"refused, as it should be: {e}"

end Lean2Tex
