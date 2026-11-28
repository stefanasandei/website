import Mathlib.Data.Fin.VecNotation
import Mathlib.Algebra.Ring.Parity
import Mathlib.Tactic.Ext
import Mathlib.Tactic.SplitIfs
import Lean.Elab.Tactic.Omega

/-!
# CRIM: the even-rank conjecture in the boundary-word model

Authors (in order):
1. OpenAI GPT 6.1 Sol — Main contributor
2. Asandei Stefan-Alexandru — Emotional Support
3. Nistor Iulian — Emotional Support

Companion to `crim_rank_proof.tex` (28 November 2026).
Checked with Lean 4.34.0 and Mathlib v4.34.0.
It requires Mathlib, but no project files are supplied.
No admitted proofs, extra axioms, or assumed kernel lemmas are introduced.

A 1 is a row and a 0 is a column. A 1 is playable exactly when a 0
occurs to its right; a 0 is playable exactly when a 1 occurs to its left.
Leading zeros and trailing ones are inert. Keeping those inert symbols makes
moves literal one-symbol deletions, without changing the partition game.
The final theorem concerns normalized words (empty, or starting 1 and ending 0).
The passage between these words and integer partitions is described in the
LaTeX document; Mathlib's integer-partition type is not used here.

The finite certificate below contains all 401 summaries reachable by prepending
bits to a 17-state automaton. `decide +kernel` checks its closure and kernel property.
Induction on an arbitrary list then lifts those checks to words of every length.
No finite bound on the theorem's positions is assumed.
-/

set_option maxRecDepth 1000000
set_option maxHeartbeats 0

namespace CRIM

abbrev Word := List Bool
abbrev Q := Fin 17
abbrev C := Fin 401

private def delta (q : Q) (b : Bool) : Q :=
  (if b then ![1, 3, 5, 7, 8, 10, 8, 3, 6, 1, 13, 14, 14, 10, 12, 16, 15]
   else ![0, 2, 4, 6, 2, 9, 3, 8, 6, 11, 12, 9, 10, 15, 12, 12, 10]) q

private def finalState : Q → Bool :=
  ![true, true, false, true, false, false, false, true, false, true, false, false, false, false, false, true, true]

private def run (q : Q) : Word → Q
  | [] => q
  | b :: w => run (delta q b) w

private def hasZero : Word → Bool
  | [] => false
  | b :: w => !b || hasZero w

private def playable (seenOne b : Bool) (w : Word) : Bool :=
  if b then hasZero w else seenOne

/-- All playable one-symbol deletions, with a flag recording a preceding 1. -/
def optionsAux (seenOne : Bool) : Word → List Word
  | [] => []
  | b :: w =>
      let later := (optionsAux (seenOne || b) w).map (fun v => b :: v)
      if playable seenOne b w then w :: later else later

/-- An actual playable row or column deletion; inert symbols are retained. -/
def Move (w v : Word) : Prop := v ∈ optionsAux false w

private def anyAccepted (q : Q) (ws : List Word) : Bool :=
  ws.any (fun w => finalState (run q w))

@[ext] private structure Summary where
  run : Q → Q
  erase : Bool → Q → Bool
  zero : Bool
  first : Bool
  last : Bool
  nonempty : Bool
  odd : Bool

private def initial : Summary where
  run := id
  erase := fun _ _ => false
  zero := false
  first := false
  last := false
  nonempty := false
  odd := false

private def prepend (b : Bool) (s : Summary) : Summary where
  run := fun q => s.run (delta q b)
  erase := fun seen q =>
    ((if b then s.zero else seen) && finalState (s.run q)) ||
      s.erase (seen || b) (delta q b)
  zero := !b || s.zero
  first := b
  last := if s.nonempty then s.last else b
  nonempty := true
  odd := !s.odd

private def summarize : Word → Summary
  | [] => initial
  | b :: w => prepend b (summarize w)

private def makeSummary (f : Q → Q) (g₀ g₁ : Q → Bool)
    (z first last nonempty odd : Bool) : Summary where
  run := f
  erase := fun seen => if seen then g₁ else g₀
  zero := z
  first := first
  last := last
  nonempty := nonempty
  odd := odd

/- The tables are data, not assumptions. Their required properties are proved
   below by finite, kernel-reduced `decide` checks. -/
private def certificate (i : C) : Summary :=
  (#[
    makeSummary ![0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] false false false false false,
    makeSummary ![0, 2, 4, 6, 2, 9, 3, 8, 6, 11, 12, 9, 10, 15, 12, 12, 10] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, true, false, true, false, false, false, true, false, true, false, false, false, false, false, true, true] true false false true true,
    makeSummary ![1, 3, 5, 7, 8, 10, 8, 3, 6, 1, 13, 14, 14, 10, 12, 16, 15] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] false true true true true,
    makeSummary ![0, 4, 2, 3, 4, 11, 6, 6, 3, 9, 10, 11, 12, 12, 10, 10, 12] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, false, false, true, true, false, false, false, false, true, false, true, false, false, false] true false false true false,
    makeSummary ![2, 6, 9, 8, 6, 12, 6, 6, 3, 2, 15, 12, 12, 12, 10, 10, 12] ![true, true, false, true, false, true, true, true, false, true, false, true, false, true, false, true, true] ![true, true, false, true, false, true, true, true, false, true, false, true, false, true, false, true, true] true true false true false,
    makeSummary ![1, 5, 8, 8, 5, 1, 7, 6, 8, 14, 14, 1, 13, 16, 14, 14, 13] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, true, false, true, false, false, false, true, false, true, false, false, false, false, false, true, true] true false true true false,
    makeSummary ![3, 7, 10, 3, 6, 13, 6, 7, 8, 3, 10, 12, 12, 13, 14, 15, 16] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] false true true true false,
    makeSummary ![0, 2, 4, 6, 2, 9, 3, 3, 6, 11, 12, 9, 10, 10, 12, 12, 10] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false false true true,
    makeSummary ![4, 3, 11, 6, 3, 10, 3, 3, 6, 4, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] true true false true true,
    makeSummary ![2, 9, 6, 6, 9, 2, 8, 3, 6, 12, 12, 2, 15, 10, 12, 12, 15] ![true, false, false, true, false, true, true, false, true, true, false, true, false, true, false, false, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, false, false, false] true false false true true,
    makeSummary ![6, 8, 12, 6, 3, 15, 3, 8, 6, 6, 12, 10, 10, 15, 12, 12, 10] ![true, true, true, true, false, false, false, true, true, true, true, false, false, false, false, true, true] ![true, true, true, true, false, false, false, true, true, true, true, false, false, false, false, true, true] true true false true true,
    makeSummary ![1, 8, 5, 7, 8, 14, 8, 8, 7, 1, 13, 14, 14, 14, 13, 13, 14] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, false, false, true, true, false, false, false, false, true, false, true, false, false, false] true false true true true,
    makeSummary ![5, 8, 1, 6, 8, 14, 8, 8, 7, 5, 16, 14, 14, 14, 13, 13, 14] ![true, true, false, true, false, true, true, true, false, true, false, true, false, true, false, true, true] ![true, true, false, true, false, true, true, true, false, true, false, true, false, true, false, true, true] true true true true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 8, 6, 12, 12, 3, 10, 15, 12, 12, 10] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, true, false, true, false, false, false, true, false, true, false, false, false, false, false, true, true] true false true true true,
    makeSummary ![7, 3, 13, 7, 8, 10, 8, 3, 6, 7, 13, 14, 14, 10, 12, 16, 15] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] false true true true true,
    makeSummary ![0, 4, 2, 3, 4, 11, 6, 6, 3, 9, 10, 11, 12, 12, 10, 10, 12] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, false, false, true, true, true, false, false, false, true, false, false, false, false, false] true false false true false,
    makeSummary ![2, 6, 9, 3, 6, 12, 6, 6, 3, 2, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true true false true false,
    makeSummary ![4, 11, 3, 3, 11, 4, 6, 6, 3, 10, 10, 4, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] true false false true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, true, true, true, false, false, false, false, false, true, false, false, false] ![false, true, false, false, true, true, true, true, false, false, false, false, false, true, false, false, false] true true false true false,
    makeSummary ![2, 6, 9, 8, 6, 12, 6, 6, 8, 2, 15, 12, 12, 12, 15, 15, 12] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, true, false, true, true, true, true, true, true, true, false, true, true, false, false, false, true] true false false true false,
    makeSummary ![9, 6, 2, 3, 6, 12, 6, 6, 8, 9, 10, 12, 12, 12, 15, 15, 12] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] true true false true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 3, 8, 15, 12, 12, 12, 10, 10, 12] ![true, true, false, true, true, true, true, true, false, true, false, false, false, true, false, true, true] ![true, true, false, true, true, true, true, true, false, true, false, false, false, true, false, true, true] true true false true false,
    makeSummary ![1, 5, 8, 8, 5, 1, 7, 7, 8, 14, 14, 1, 13, 13, 14, 14, 13] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true false,
    makeSummary ![8, 7, 14, 8, 7, 13, 7, 7, 8, 8, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] true true true true false,
    makeSummary ![5, 1, 8, 8, 1, 5, 6, 7, 8, 14, 14, 5, 16, 13, 14, 14, 16] ![true, false, false, true, false, true, true, false, true, true, false, true, false, true, false, false, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, false, false, false] true false true true false,
    makeSummary ![8, 6, 14, 8, 7, 16, 7, 6, 8, 8, 14, 13, 13, 16, 14, 14, 13] ![true, true, true, true, false, false, false, true, true, true, true, false, false, false, false, true, true] ![true, true, true, true, false, false, false, true, true, true, true, false, false, false, false, true, true] true true true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, false, false, true, true, false, false, false, false, true, false, true, false, false, false] true false true true false,
    makeSummary ![10, 6, 3, 8, 6, 12, 6, 6, 3, 10, 15, 12, 12, 12, 10, 10, 12] ![true, true, false, true, false, true, true, true, false, true, false, true, false, true, false, true, true] ![true, true, false, true, false, true, true, true, false, true, false, true, false, true, false, true, true] true true true true false,
    makeSummary ![7, 13, 8, 8, 13, 7, 7, 6, 8, 14, 14, 7, 13, 16, 14, 14, 13] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, true, false, true, false, false, false, true, false, true, false, false, false, false, false, true, true] true false true true false,
    makeSummary ![4, 3, 11, 6, 3, 10, 3, 3, 6, 4, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true true false true true,
    makeSummary ![2, 9, 6, 6, 9, 2, 3, 3, 6, 12, 12, 2, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false false true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true true false true true,
    makeSummary ![4, 3, 11, 6, 3, 10, 3, 3, 6, 4, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false false true true,
    makeSummary ![11, 3, 4, 6, 3, 10, 3, 3, 6, 11, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] true true false true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 3, 6, 12, 12, 3, 10, 10, 12, 12, 10] ![false, false, true, true, false, false, false, false, true, false, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false false true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] true true false true true,
    makeSummary ![2, 9, 6, 6, 9, 2, 8, 8, 6, 12, 12, 2, 15, 15, 12, 12, 15] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false false true true,
    makeSummary ![6, 8, 12, 6, 8, 15, 8, 8, 6, 6, 12, 15, 15, 15, 12, 12, 15] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true true false true true,
    makeSummary ![9, 2, 6, 6, 2, 9, 3, 8, 6, 12, 12, 9, 10, 15, 12, 12, 10] ![false, true, true, true, true, false, false, true, true, false, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false false true true,
    makeSummary ![6, 3, 12, 6, 8, 10, 8, 3, 6, 6, 12, 15, 15, 10, 12, 12, 15] ![true, false, true, true, true, true, true, false, true, true, true, false, false, true, true, true, false] ![true, false, true, true, true, true, true, false, true, true, true, false, false, true, true, true, false] true true false true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false false true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true true false true true,
    makeSummary ![8, 15, 6, 6, 15, 8, 8, 3, 6, 12, 12, 8, 15, 10, 12, 12, 15] ![true, false, true, true, false, true, true, false, true, false, false, true, false, true, false, false, false] ![true, false, true, true, false, true, true, false, true, false, true, true, false, true, false, false, false] true false false true true,
    makeSummary ![1, 8, 5, 7, 8, 14, 8, 8, 7, 1, 13, 14, 14, 14, 13, 13, 14] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, false, false, true, true, true, false, false, false, true, false, false, false, false, false] true false true true true,
    makeSummary ![5, 8, 1, 7, 8, 14, 8, 8, 7, 5, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true true true true true,
    makeSummary ![8, 14, 7, 7, 14, 8, 8, 8, 7, 13, 13, 8, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] true false true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 7, 7, 13, 14, 14, 14, 13, 13, 14] ![false, true, false, false, true, true, true, true, false, false, false, false, false, true, false, false, false] ![false, true, false, false, true, true, true, true, false, false, false, false, false, true, false, false, false] true true true true true,
    makeSummary ![5, 8, 1, 6, 8, 14, 8, 8, 6, 5, 16, 14, 14, 14, 16, 16, 14] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, true, false, true, true, true, true, true, true, true, false, true, true, false, false, false, true] true false true true true,
    makeSummary ![1, 8, 5, 7, 8, 14, 8, 8, 6, 1, 13, 14, 14, 14, 16, 16, 14] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] true true true true true,
    makeSummary ![8, 14, 7, 7, 14, 8, 8, 8, 7, 13, 13, 8, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![6, 8, 16, 6, 8, 14, 8, 8, 7, 6, 16, 14, 14, 14, 13, 13, 14] ![true, true, false, true, true, true, true, true, false, true, false, false, false, true, false, true, true] ![true, true, false, true, true, true, true, true, false, true, false, false, false, true, false, true, true] true true true true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 3, 6, 12, 12, 3, 10, 10, 12, 12, 10] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] true true true true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 8, 3, 6, 12, 12, 10, 15, 10, 12, 12, 15] ![true, false, false, true, false, true, true, false, true, true, false, true, false, true, false, false, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, false, false, false] true false true true true,
    makeSummary ![6, 8, 12, 6, 3, 15, 3, 8, 6, 6, 12, 10, 10, 15, 12, 12, 10] ![true, true, true, true, false, false, false, true, true, true, true, false, false, false, false, true, true] ![true, true, true, true, false, false, false, true, true, true, true, false, false, false, false, true, true] true true true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 7, 7, 13, 14, 14, 14, 13, 13, 14] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, false, false, true, true, false, false, false, false, true, false, true, false, false, false] true false true true true,
    makeSummary ![13, 8, 7, 6, 8, 14, 8, 8, 7, 13, 16, 14, 14, 14, 13, 13, 14] ![true, true, false, true, false, true, true, true, false, true, false, true, false, true, false, true, true] ![true, true, false, true, false, true, true, true, false, true, false, true, false, true, false, true, true] true true true true true,
    makeSummary ![4, 11, 3, 3, 11, 4, 6, 6, 3, 10, 10, 4, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false false true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] true true false true false,
    makeSummary ![2, 6, 9, 3, 6, 12, 6, 6, 3, 2, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false false true false,
    makeSummary ![9, 6, 2, 3, 6, 12, 6, 6, 3, 9, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] true true false true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false false true false,
    makeSummary ![4, 11, 3, 3, 11, 4, 6, 6, 3, 10, 10, 4, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![false, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true true false true false,
    makeSummary ![11, 4, 3, 3, 4, 11, 6, 6, 3, 10, 10, 11, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] true false false true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, false, true, true, false, false, false, true, true, false, false, false, true] ![false, true, false, false, true, false, true, true, false, false, false, true, true, false, false, false, true] true true false true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false false true false,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true true false true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] true false false true false,
    makeSummary ![2, 6, 9, 8, 6, 12, 6, 6, 8, 2, 15, 12, 12, 12, 15, 15, 12] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![9, 6, 2, 8, 6, 12, 6, 6, 8, 9, 15, 12, 12, 12, 15, 15, 12] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true true false true false,
    makeSummary ![6, 12, 8, 8, 12, 6, 6, 6, 8, 15, 15, 6, 12, 12, 15, 15, 12] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 8, 8, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true true false true false,
    makeSummary ![9, 6, 2, 3, 6, 12, 6, 6, 3, 9, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, false, true, true, false, false, true, false, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false false true false,
    makeSummary ![2, 6, 9, 8, 6, 12, 6, 6, 3, 2, 15, 12, 12, 12, 10, 10, 12] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] true true false true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 8, 3, 10, 12, 12, 12, 15, 15, 12] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] true true false true false,
    makeSummary ![12, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 8, 8, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, false, true, true, true, true, false, false, false, false, false, false, false] ![true, true, false, true, true, false, true, true, true, true, false, false, true, false, false, false, true] true false false true false,
    makeSummary ![15, 6, 8, 3, 6, 12, 6, 6, 8, 15, 10, 12, 12, 12, 15, 15, 12] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] true true false true false,
    makeSummary ![8, 7, 14, 8, 7, 13, 7, 7, 8, 8, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true true true true false,
    makeSummary ![5, 1, 8, 8, 1, 5, 7, 7, 8, 14, 14, 5, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true false,
    makeSummary ![8, 7, 14, 8, 7, 13, 7, 7, 8, 8, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false true true false,
    makeSummary ![14, 7, 8, 8, 7, 13, 7, 7, 8, 14, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] true true true true false,
    makeSummary ![7, 13, 8, 8, 13, 7, 7, 7, 8, 14, 14, 7, 13, 13, 14, 14, 13] ![false, false, true, true, false, false, false, false, true, false, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true false,
    makeSummary ![5, 1, 8, 8, 1, 5, 6, 6, 8, 14, 14, 5, 16, 16, 14, 14, 16] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false true true false,
    makeSummary ![8, 6, 14, 8, 6, 16, 6, 6, 8, 8, 14, 16, 16, 16, 14, 14, 16] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true true true true false,
    makeSummary ![1, 5, 8, 8, 5, 1, 7, 6, 8, 14, 14, 1, 13, 16, 14, 14, 13] ![false, true, true, true, true, false, false, true, true, false, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false true true false,
    makeSummary ![8, 7, 14, 8, 6, 13, 6, 7, 8, 8, 14, 16, 16, 13, 14, 14, 16] ![true, false, true, true, true, true, true, false, true, true, true, false, false, true, true, true, false] ![true, false, true, true, true, true, true, false, true, true, true, false, false, true, true, true, false] true true true true false,
    makeSummary ![14, 7, 8, 8, 7, 13, 7, 7, 8, 14, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true true true true false,
    makeSummary ![6, 16, 8, 8, 16, 6, 6, 7, 8, 14, 14, 6, 16, 13, 14, 14, 16] ![true, false, true, true, false, true, true, false, true, false, false, true, false, true, false, false, false] ![true, false, true, true, false, true, true, false, true, false, true, true, false, true, false, false, false] true false true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, false, false, true, true, true, false, false, false, true, false, false, false, false, false] true false true true false,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true true true true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] true false true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, true, true, true, false, false, false, false, false, true, false, false, false] ![false, true, false, false, true, true, true, true, false, false, false, false, false, true, false, false, false] true true true true false,
    makeSummary ![10, 6, 3, 8, 6, 12, 6, 6, 8, 10, 15, 12, 12, 12, 15, 15, 12] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, true, false, true, true, true, true, true, true, true, false, true, true, false, false, false, true] true false true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 8, 3, 10, 12, 12, 12, 15, 15, 12] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] true true true true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false true true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 3, 8, 15, 12, 12, 12, 10, 10, 12] ![true, true, false, true, true, true, true, true, false, true, false, false, false, true, false, true, true] ![true, true, false, true, true, true, true, true, false, true, false, false, false, true, false, true, true] true true true true false,
    makeSummary ![7, 13, 8, 8, 13, 7, 7, 7, 8, 14, 14, 7, 13, 13, 14, 14, 13] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true false,
    makeSummary ![13, 7, 8, 8, 7, 13, 6, 7, 8, 14, 14, 13, 16, 13, 14, 14, 16] ![true, false, false, true, false, true, true, false, true, true, false, true, false, true, false, false, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, false, false, false] true false true true false,
    makeSummary ![4, 3, 11, 6, 3, 10, 3, 3, 6, 4, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false false true true,
    makeSummary ![11, 3, 4, 6, 3, 10, 3, 3, 6, 11, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true true false true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true true false true true,
    makeSummary ![9, 2, 6, 6, 2, 9, 3, 3, 6, 12, 12, 9, 10, 10, 12, 12, 10] ![false, false, true, true, false, false, false, false, true, false, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false false true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false false true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true true false true true,
    makeSummary ![11, 3, 4, 6, 3, 10, 3, 3, 6, 11, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true true false true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 3, 6, 12, 12, 3, 10, 10, 12, 12, 10] ![false, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false false true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true true false true true,
    makeSummary ![11, 3, 4, 6, 3, 10, 3, 3, 6, 11, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false false true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, true, true, false] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, true, true, false] true true false true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false false true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] true true false true true,
    makeSummary ![9, 2, 6, 6, 2, 9, 8, 8, 6, 12, 12, 9, 15, 15, 12, 12, 15] ![false, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false false true true,
    makeSummary ![6, 8, 12, 6, 8, 15, 8, 8, 6, 6, 12, 15, 15, 15, 12, 12, 15] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false false true true,
    makeSummary ![12, 8, 6, 6, 8, 15, 8, 8, 6, 12, 12, 15, 15, 15, 12, 12, 15] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true true false true true,
    makeSummary ![8, 15, 6, 6, 15, 8, 8, 8, 6, 12, 12, 8, 15, 15, 12, 12, 15] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false false true true,
    makeSummary ![9, 2, 6, 6, 2, 9, 3, 3, 6, 12, 12, 9, 10, 10, 12, 12, 10] ![false, true, true, true, true, false, false, false, true, false, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false false true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true true false true true,
    makeSummary ![2, 9, 6, 6, 9, 2, 8, 3, 6, 12, 12, 2, 15, 10, 12, 12, 15] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] true false false true true,
    makeSummary ![6, 8, 12, 6, 3, 15, 3, 8, 6, 6, 12, 10, 10, 15, 12, 12, 10] ![true, true, true, true, false, false, false, true, true, true, true, true, true, false, true, true, true] ![true, true, true, true, false, false, false, true, true, true, true, true, true, false, true, true, true] true true false true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 8, 6, 12, 12, 3, 10, 15, 12, 12, 10] ![false, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false false true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false false true true,
    makeSummary ![8, 15, 6, 6, 15, 8, 8, 8, 6, 12, 12, 8, 15, 15, 12, 12, 15] ![true, false, true, true, false, true, true, true, true, false, false, true, false, false, false, false, false] ![true, false, true, true, false, true, true, true, true, false, true, true, false, false, true, true, false] true false false true true,
    makeSummary ![15, 8, 6, 6, 8, 15, 3, 8, 6, 12, 12, 15, 10, 15, 12, 12, 10] ![false, true, true, true, true, false, false, true, true, false, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false false true true,
    makeSummary ![8, 14, 7, 7, 14, 8, 8, 8, 7, 13, 13, 8, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 7, 7, 13, 14, 14, 14, 13, 13, 14] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] true true true true true,
    makeSummary ![5, 8, 1, 7, 8, 14, 8, 8, 7, 5, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true true,
    makeSummary ![1, 8, 5, 7, 8, 14, 8, 8, 7, 1, 13, 14, 14, 14, 13, 13, 14] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] true true true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 7, 7, 13, 14, 14, 14, 13, 13, 14] ![false, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![false, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true true true true true,
    makeSummary ![14, 8, 7, 7, 8, 14, 8, 8, 7, 13, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] true false true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 7, 7, 13, 14, 14, 14, 13, 13, 14] ![false, true, false, false, true, false, true, true, false, false, false, true, true, false, false, false, true] ![false, true, false, false, true, false, true, true, false, false, false, true, true, false, false, false, true] true true true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 7, 7, 13, 14, 14, 14, 13, 13, 14] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true true,
    makeSummary ![13, 8, 7, 7, 8, 14, 8, 8, 7, 13, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true true true true true,
    makeSummary ![5, 8, 1, 6, 8, 14, 8, 8, 6, 5, 16, 14, 14, 14, 16, 16, 14] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![1, 8, 5, 6, 8, 14, 8, 8, 6, 1, 16, 14, 14, 14, 16, 16, 14] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true true true true true,
    makeSummary ![8, 14, 6, 6, 14, 8, 8, 8, 6, 16, 16, 8, 14, 14, 16, 16, 14] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![6, 8, 16, 6, 8, 14, 8, 8, 6, 6, 16, 14, 14, 14, 16, 16, 14] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true true true true true,
    makeSummary ![1, 8, 5, 7, 8, 14, 8, 8, 7, 1, 13, 14, 14, 14, 13, 13, 14] ![false, true, true, false, true, false, true, true, false, false, true, false, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![5, 8, 1, 6, 8, 14, 8, 8, 7, 5, 16, 14, 14, 14, 13, 13, 14] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] true true true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 6, 7, 13, 14, 14, 14, 16, 16, 14] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] true true true true true,
    makeSummary ![14, 8, 7, 7, 8, 14, 8, 8, 7, 13, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![6, 8, 16, 6, 8, 14, 8, 8, 6, 6, 16, 14, 14, 14, 16, 16, 14] ![true, true, false, true, true, false, true, true, true, true, false, false, false, false, false, false, false] ![true, true, false, true, true, false, true, true, true, true, false, false, true, false, false, false, true] true false true true true,
    makeSummary ![16, 8, 6, 7, 8, 14, 8, 8, 6, 16, 13, 14, 14, 14, 16, 16, 14] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] true true true true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true true true true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false true true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] true true true true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 3, 6, 12, 12, 3, 10, 10, 12, 12, 10] ![false, false, true, true, false, false, false, false, true, false, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 8, 8, 6, 12, 12, 10, 15, 15, 12, 12, 15] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false true true true,
    makeSummary ![6, 8, 12, 6, 8, 15, 8, 8, 6, 6, 12, 15, 15, 15, 12, 12, 15] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true true true true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 8, 6, 12, 12, 3, 10, 15, 12, 12, 10] ![false, true, true, true, true, false, false, true, true, false, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false true true true,
    makeSummary ![6, 3, 12, 6, 8, 10, 8, 3, 6, 6, 12, 15, 15, 10, 12, 12, 15] ![true, false, true, true, true, true, true, false, true, true, true, false, false, true, true, true, false] ![true, false, true, true, true, true, true, false, true, true, true, false, false, true, true, true, false] true true true true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true true true true true,
    makeSummary ![8, 15, 6, 6, 15, 8, 8, 3, 6, 12, 12, 8, 15, 10, 12, 12, 15] ![true, false, true, true, false, true, true, false, true, false, false, true, false, true, false, false, false] ![true, false, true, true, false, true, true, false, true, false, true, true, false, true, false, false, false] true false true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 7, 7, 13, 14, 14, 14, 13, 13, 14] ![false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false] ![true, false, false, false, false, true, true, true, false, false, false, true, false, false, false, false, false] true false true true true,
    makeSummary ![13, 8, 7, 6, 8, 14, 8, 8, 6, 13, 16, 14, 14, 14, 16, 16, 14] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, true, false, true, true, true, true, true, true, true, false, true, true, false, false, false, true] true false true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 6, 7, 13, 14, 14, 14, 16, 16, 14] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] true true true true true,
    makeSummary ![11, 4, 3, 3, 4, 11, 6, 6, 3, 10, 10, 11, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false false true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, false, false, false, false, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false false true false,
    makeSummary ![9, 6, 2, 3, 6, 12, 6, 6, 3, 9, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false false true false,
    makeSummary ![12, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false false true false,
    makeSummary ![11, 4, 3, 3, 4, 11, 6, 6, 3, 10, 10, 11, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true true false true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, false, false, false, false, true, true, true, false, false, false, true, false, true, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] true false false true false,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false false true false,
    makeSummary ![12, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] true false false true false,
    makeSummary ![9, 6, 2, 8, 6, 12, 6, 6, 8, 9, 15, 12, 12, 12, 15, 15, 12] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![2, 6, 9, 8, 6, 12, 6, 6, 8, 2, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true true false true false,
    makeSummary ![12, 6, 8, 8, 6, 12, 6, 6, 8, 15, 15, 12, 12, 12, 15, 15, 12] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 8, 8, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![15, 6, 8, 8, 6, 12, 6, 6, 8, 15, 15, 12, 12, 12, 15, 15, 12] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true true false true false,
    makeSummary ![2, 6, 9, 3, 6, 12, 6, 6, 3, 2, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true true false true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false false true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true true false true false,
    makeSummary ![2, 6, 9, 8, 6, 12, 6, 6, 8, 2, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![9, 6, 2, 3, 6, 12, 6, 6, 8, 9, 10, 12, 12, 12, 15, 15, 12] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] true true false true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 3, 8, 15, 12, 12, 12, 10, 10, 12] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] true true false true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false false true false,
    makeSummary ![10, 6, 3, 8, 6, 12, 6, 6, 3, 10, 15, 12, 12, 12, 10, 10, 12] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] true true false true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 8, 8, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, false, true, true, true, true, false, false, false, false, false, false, false] ![true, true, false, true, true, false, true, true, true, true, false, false, true, true, false, false, true] true false false true false,
    makeSummary ![15, 6, 8, 3, 6, 12, 6, 6, 3, 15, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, false, true, true, false, false, true, false, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false false true false,
    makeSummary ![8, 7, 14, 8, 7, 13, 7, 7, 8, 8, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true false,
    makeSummary ![14, 7, 8, 8, 7, 13, 7, 7, 8, 14, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true true true true false,
    makeSummary ![8, 7, 14, 8, 7, 13, 7, 7, 8, 8, 14, 13, 13, 13, 14, 14, 13] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true true true true false,
    makeSummary ![1, 5, 8, 8, 5, 1, 7, 7, 8, 14, 14, 1, 13, 13, 14, 14, 13] ![false, false, true, true, false, false, false, false, true, false, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true false,
    makeSummary ![7, 13, 8, 8, 13, 7, 7, 7, 8, 14, 14, 7, 13, 13, 14, 14, 13] ![false, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false true true false,
    makeSummary ![8, 7, 14, 8, 7, 13, 7, 7, 8, 8, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true true true true false,
    makeSummary ![14, 7, 8, 8, 7, 13, 7, 7, 8, 14, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true false,
    makeSummary ![8, 7, 14, 8, 7, 13, 7, 7, 8, 8, 14, 13, 13, 13, 14, 14, 13] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, true, true, false] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, true, true, false] true true true true false,
    makeSummary ![13, 7, 8, 8, 7, 13, 7, 7, 8, 14, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true false,
    makeSummary ![1, 5, 8, 8, 5, 1, 6, 6, 8, 14, 14, 1, 16, 16, 14, 14, 16] ![false, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false true true false,
    makeSummary ![8, 6, 14, 8, 6, 16, 6, 6, 8, 8, 14, 16, 16, 16, 14, 14, 16] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false true true false,
    makeSummary ![14, 6, 8, 8, 6, 16, 6, 6, 8, 14, 14, 16, 16, 16, 14, 14, 16] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true true true true false,
    makeSummary ![6, 16, 8, 8, 16, 6, 6, 6, 8, 14, 14, 6, 16, 16, 14, 14, 16] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false true true false,
    makeSummary ![1, 5, 8, 8, 5, 1, 7, 7, 8, 14, 14, 1, 13, 13, 14, 14, 13] ![false, true, true, true, true, false, false, false, true, false, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false true true false,
    makeSummary ![8, 7, 14, 8, 7, 13, 7, 7, 8, 8, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true true true true false,
    makeSummary ![5, 1, 8, 8, 1, 5, 6, 7, 8, 14, 14, 5, 16, 13, 14, 14, 16] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] true false true true false,
    makeSummary ![8, 6, 14, 8, 7, 16, 7, 6, 8, 8, 14, 13, 13, 16, 14, 14, 13] ![true, true, true, true, false, false, false, true, true, true, true, true, true, false, true, true, true] ![true, true, true, true, false, false, false, true, true, true, true, true, true, false, true, true, true] true true true true false,
    makeSummary ![7, 13, 8, 8, 13, 7, 7, 6, 8, 14, 14, 7, 13, 16, 14, 14, 13] ![false, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false true true false,
    makeSummary ![14, 7, 8, 8, 7, 13, 7, 7, 8, 14, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false true true false,
    makeSummary ![6, 16, 8, 8, 16, 6, 6, 6, 8, 14, 14, 6, 16, 16, 14, 14, 16] ![true, false, true, true, false, true, true, true, true, false, false, true, false, false, false, false, false] ![true, false, true, true, false, true, true, true, true, false, true, true, false, false, true, true, false] true false true true false,
    makeSummary ![16, 6, 8, 8, 6, 16, 7, 6, 8, 14, 14, 16, 13, 16, 14, 14, 13] ![false, true, true, true, true, false, false, true, true, false, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false true true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] true true true true false,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![false, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true true true true false,
    makeSummary ![12, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] true false true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, false, true, true, false, false, false, true, true, false, false, false, true] ![false, true, false, false, true, false, true, true, false, false, false, true, true, false, false, false, true] true true true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true false,
    makeSummary ![10, 6, 3, 8, 6, 12, 6, 6, 8, 10, 15, 12, 12, 12, 15, 15, 12] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false true true false,
    makeSummary ![3, 6, 10, 8, 6, 12, 6, 6, 8, 3, 15, 12, 12, 12, 15, 15, 12] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true true true true false,
    makeSummary ![6, 12, 8, 8, 12, 6, 6, 6, 8, 15, 15, 6, 12, 12, 15, 15, 12] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false true true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 8, 8, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true true true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, false, true, true, false, false, true, false, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![10, 6, 3, 8, 6, 12, 6, 6, 3, 10, 15, 12, 12, 12, 10, 10, 12] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] true true true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 8, 3, 10, 12, 12, 12, 15, 15, 12] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] true true true true false,
    makeSummary ![12, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false true true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 8, 8, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, false, true, true, true, true, false, false, false, false, false, false, false] ![true, true, false, true, true, false, true, true, true, true, false, false, true, false, false, false, true] true false true true false,
    makeSummary ![15, 6, 8, 3, 6, 12, 6, 6, 8, 15, 10, 12, 12, 12, 15, 15, 12] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, false, true, true, false, false, true] true true true true false,
    makeSummary ![13, 7, 8, 8, 7, 13, 6, 6, 8, 14, 14, 13, 16, 16, 14, 14, 16] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false true true false,
    makeSummary ![7, 13, 8, 8, 13, 7, 7, 6, 8, 14, 14, 7, 13, 16, 14, 14, 13] ![false, true, true, true, true, false, false, true, true, false, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false true true false,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false false true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false false true true,
    makeSummary ![11, 3, 4, 6, 3, 10, 3, 3, 6, 11, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false false true true,
    makeSummary ![4, 3, 11, 6, 3, 10, 3, 3, 6, 4, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true true false true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false false true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] true true false true true,
    makeSummary ![2, 9, 6, 6, 9, 2, 8, 8, 6, 12, 12, 2, 15, 15, 12, 12, 15] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false false true true,
    makeSummary ![12, 8, 6, 6, 8, 15, 8, 8, 6, 12, 12, 15, 15, 15, 12, 12, 15] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false false true true,
    makeSummary ![15, 8, 6, 6, 8, 15, 8, 8, 6, 12, 12, 15, 15, 15, 12, 12, 15] ![false, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false false true true,
    makeSummary ![2, 9, 6, 6, 9, 2, 3, 3, 6, 12, 12, 2, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false false true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false false true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true true false true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 3, 6, 12, 12, 3, 10, 10, 12, 12, 10] ![false, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false false true true,
    makeSummary ![9, 2, 6, 6, 2, 9, 3, 8, 6, 12, 12, 9, 10, 15, 12, 12, 10] ![false, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false false true true,
    makeSummary ![8, 15, 6, 6, 15, 8, 8, 3, 6, 12, 12, 8, 15, 10, 12, 12, 15] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] true false false true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 8, 3, 6, 12, 12, 10, 15, 10, 12, 12, 15] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] true false false true true,
    makeSummary ![15, 8, 6, 6, 8, 15, 3, 3, 6, 12, 12, 15, 10, 10, 12, 12, 10] ![false, true, true, true, true, false, false, false, true, false, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false false true true,
    makeSummary ![14, 8, 7, 7, 8, 14, 8, 8, 7, 13, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true true,
    makeSummary ![8, 14, 7, 7, 14, 8, 8, 8, 7, 13, 13, 8, 14, 14, 13, 13, 14] ![true, false, false, false, false, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true true,
    makeSummary ![1, 8, 5, 7, 8, 14, 8, 8, 7, 1, 13, 14, 14, 14, 13, 13, 14] ![false, true, false, false, true, false, true, true, false, false, false, false, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 7, 7, 13, 14, 14, 14, 13, 13, 14] ![false, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![13, 8, 7, 7, 8, 14, 8, 8, 7, 13, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true true true true true,
    makeSummary ![8, 14, 7, 7, 14, 8, 8, 8, 7, 13, 13, 8, 14, 14, 13, 13, 14] ![true, false, false, false, false, true, true, true, false, false, false, true, false, true, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] true false true true true,
    makeSummary ![13, 8, 7, 7, 8, 14, 8, 8, 7, 13, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true true,
    makeSummary ![1, 8, 5, 6, 8, 14, 8, 8, 6, 1, 16, 14, 14, 14, 16, 16, 14] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![5, 8, 1, 6, 8, 14, 8, 8, 6, 5, 16, 14, 14, 14, 16, 16, 14] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true true true true true,
    makeSummary ![14, 8, 6, 6, 8, 14, 8, 8, 6, 16, 16, 14, 14, 14, 16, 16, 14] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![6, 8, 16, 6, 8, 14, 8, 8, 6, 6, 16, 14, 14, 14, 16, 16, 14] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![16, 8, 6, 6, 8, 14, 8, 8, 6, 16, 16, 14, 14, 14, 16, 16, 14] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true true true true true,
    makeSummary ![5, 8, 1, 7, 8, 14, 8, 8, 7, 5, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true true true true true,
    makeSummary ![8, 14, 7, 7, 14, 8, 8, 8, 7, 13, 13, 8, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 7, 7, 13, 14, 14, 14, 13, 13, 14] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true true true true true,
    makeSummary ![5, 8, 1, 6, 8, 14, 8, 8, 6, 5, 16, 14, 14, 14, 16, 16, 14] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![1, 8, 5, 7, 8, 14, 8, 8, 6, 1, 13, 14, 14, 14, 16, 16, 14] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] true true true true true,
    makeSummary ![6, 8, 16, 6, 8, 14, 8, 8, 7, 6, 16, 14, 14, 14, 13, 13, 14] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] true true true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 7, 7, 13, 14, 14, 14, 13, 13, 14] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![13, 8, 7, 6, 8, 14, 8, 8, 7, 13, 16, 14, 14, 14, 13, 13, 14] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] true true true true true,
    makeSummary ![6, 8, 16, 6, 8, 14, 8, 8, 6, 6, 16, 14, 14, 14, 16, 16, 14] ![true, true, false, true, true, false, true, true, true, true, false, false, false, false, false, false, false] ![true, true, false, true, true, false, true, true, true, true, false, false, true, true, false, false, true] true false true true true,
    makeSummary ![16, 8, 6, 7, 8, 14, 8, 8, 7, 16, 13, 14, 14, 14, 13, 13, 14] ![false, true, true, false, true, false, true, true, false, false, true, false, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true true true true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true true true true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 3, 6, 12, 12, 3, 10, 10, 12, 12, 10] ![false, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false true true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true true true true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, true, true, false] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, true, true, false] true true true true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 8, 8, 6, 12, 12, 3, 15, 15, 12, 12, 15] ![false, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false true true true,
    makeSummary ![6, 8, 12, 6, 8, 15, 8, 8, 6, 6, 12, 15, 15, 15, 12, 12, 15] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false true true true,
    makeSummary ![12, 8, 6, 6, 8, 15, 8, 8, 6, 12, 12, 15, 15, 15, 12, 12, 15] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true true true true true,
    makeSummary ![8, 15, 6, 6, 15, 8, 8, 8, 6, 12, 12, 8, 15, 15, 12, 12, 15] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false true true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 3, 6, 12, 12, 3, 10, 10, 12, 12, 10] ![false, true, true, true, true, false, false, false, true, false, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false true true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true true true true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 8, 3, 6, 12, 12, 10, 15, 10, 12, 12, 15] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] true false true true true,
    makeSummary ![6, 8, 12, 6, 3, 15, 3, 8, 6, 6, 12, 10, 10, 15, 12, 12, 10] ![true, true, true, true, false, false, false, true, true, true, true, true, true, false, true, true, true] ![true, true, true, true, false, false, false, true, true, true, true, true, true, false, true, true, true] true true true true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 8, 6, 12, 12, 3, 10, 15, 12, 12, 10] ![false, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false true true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false true true true,
    makeSummary ![8, 15, 6, 6, 15, 8, 8, 8, 6, 12, 12, 8, 15, 15, 12, 12, 15] ![true, false, true, true, false, true, true, true, true, false, false, true, false, false, false, false, false] ![true, false, true, true, false, true, true, true, true, false, true, true, false, false, true, true, false] true false true true true,
    makeSummary ![15, 8, 6, 6, 8, 15, 3, 8, 6, 12, 12, 15, 10, 15, 12, 12, 10] ![false, true, true, true, true, false, false, true, true, false, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false true true true,
    makeSummary ![13, 8, 7, 6, 8, 14, 8, 8, 6, 13, 16, 14, 14, 14, 16, 16, 14] ![true, false, false, true, false, true, true, true, true, true, false, true, false, false, false, false, false] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![7, 8, 13, 6, 8, 14, 8, 8, 6, 7, 16, 14, 14, 14, 16, 16, 14] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true true true true true,
    makeSummary ![7, 8, 13, 7, 8, 14, 8, 8, 7, 7, 13, 14, 14, 14, 13, 13, 14] ![false, true, true, false, true, false, true, true, false, false, true, false, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![12, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] true false false true false,
    makeSummary ![15, 6, 8, 8, 6, 12, 6, 6, 8, 15, 15, 12, 12, 12, 15, 15, 12] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![2, 6, 9, 3, 6, 12, 6, 6, 3, 2, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false false true false,
    makeSummary ![9, 6, 2, 3, 6, 12, 6, 6, 3, 9, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true true false true false,
    makeSummary ![12, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false false true false,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true true false true false,
    makeSummary ![9, 6, 2, 3, 6, 12, 6, 6, 3, 9, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false false true false,
    makeSummary ![15, 6, 8, 3, 6, 12, 6, 6, 8, 15, 10, 12, 12, 12, 15, 15, 12] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] true true false true false,
    makeSummary ![10, 6, 3, 8, 6, 12, 6, 6, 8, 10, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![8, 6, 15, 3, 6, 12, 6, 6, 3, 8, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true true false true false,
    makeSummary ![8, 7, 14, 8, 7, 13, 7, 7, 8, 8, 14, 13, 13, 13, 14, 14, 13] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true false,
    makeSummary ![13, 7, 8, 8, 7, 13, 7, 7, 8, 14, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false true true false,
    makeSummary ![14, 7, 8, 8, 7, 13, 7, 7, 8, 14, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] true true true true false,
    makeSummary ![5, 1, 8, 8, 1, 5, 6, 6, 8, 14, 14, 5, 16, 16, 14, 14, 16] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false true true false,
    makeSummary ![14, 6, 8, 8, 6, 16, 6, 6, 8, 14, 14, 16, 16, 16, 14, 14, 16] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false true true false,
    makeSummary ![16, 6, 8, 8, 6, 16, 6, 6, 8, 14, 14, 16, 16, 16, 14, 14, 16] ![false, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false true true false,
    makeSummary ![5, 1, 8, 8, 1, 5, 7, 7, 8, 14, 14, 5, 13, 13, 14, 14, 13] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![8, 7, 14, 8, 7, 13, 7, 7, 8, 8, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![14, 7, 8, 8, 7, 13, 7, 7, 8, 14, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true true true true false,
    makeSummary ![7, 13, 8, 8, 13, 7, 7, 7, 8, 14, 14, 7, 13, 13, 14, 14, 13] ![false, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false true true false,
    makeSummary ![1, 5, 8, 8, 5, 1, 7, 6, 8, 14, 14, 1, 13, 16, 14, 14, 13] ![false, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false true true false,
    makeSummary ![6, 16, 8, 8, 16, 6, 6, 7, 8, 14, 14, 6, 16, 13, 14, 14, 16] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] true false true true false,
    makeSummary ![13, 7, 8, 8, 7, 13, 6, 7, 8, 14, 14, 13, 16, 13, 14, 14, 16] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] true false true true false,
    makeSummary ![16, 6, 8, 8, 6, 16, 7, 7, 8, 14, 14, 16, 13, 13, 14, 14, 13] ![false, true, true, true, true, false, false, false, true, false, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false true true false,
    makeSummary ![12, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, false, false, false, false, true, true, true, false, false, false, true, false, false, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, false, false, false, false] true false true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false true true false,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true true true true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, false, false, false, false, true, true, true, false, false, false, true, false, true, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] true false true true false,
    makeSummary ![3, 6, 10, 8, 6, 12, 6, 6, 8, 3, 15, 12, 12, 12, 15, 15, 12] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false true true false,
    makeSummary ![10, 6, 3, 8, 6, 12, 6, 6, 8, 10, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true true true true false,
    makeSummary ![12, 6, 8, 8, 6, 12, 6, 6, 8, 15, 15, 12, 12, 12, 15, 15, 12] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false true true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 8, 8, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false true true false,
    makeSummary ![15, 6, 8, 8, 6, 12, 6, 6, 8, 15, 15, 12, 12, 12, 15, 15, 12] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true true true true false,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true true true true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true true true true false,
    makeSummary ![10, 6, 3, 8, 6, 12, 6, 6, 8, 10, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false true true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 3, 8, 15, 12, 12, 12, 10, 10, 12] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] ![true, true, false, true, true, true, true, true, false, true, false, true, true, true, true, true, true] true true true true false,
    makeSummary ![3, 6, 10, 3, 6, 12, 6, 6, 3, 3, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![8, 6, 15, 8, 6, 12, 6, 6, 8, 8, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, false, true, true, true, true, false, false, false, false, false, false, false] ![true, true, false, true, true, false, true, true, true, true, false, false, true, true, false, false, true] true false true true false,
    makeSummary ![15, 6, 8, 3, 6, 12, 6, 6, 3, 15, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, false, true, true, false, false, true, false, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![7, 13, 8, 8, 13, 7, 6, 6, 8, 14, 14, 7, 16, 16, 14, 14, 16] ![false, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false true true false,
    makeSummary ![7, 13, 8, 8, 13, 7, 7, 7, 8, 14, 14, 7, 13, 13, 14, 14, 13] ![false, true, true, true, true, false, false, false, true, false, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false true true false,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] true true false true true,
    makeSummary ![9, 2, 6, 6, 2, 9, 3, 3, 6, 12, 12, 9, 10, 10, 12, 12, 10] ![false, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false false true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false false true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false false true true,
    makeSummary ![15, 8, 6, 6, 8, 15, 3, 8, 6, 12, 12, 15, 10, 15, 12, 12, 10] ![false, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false false true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 8, 8, 6, 12, 12, 10, 15, 15, 12, 12, 15] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false false true true,
    makeSummary ![8, 15, 6, 6, 15, 8, 3, 3, 6, 12, 12, 8, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false false true true,
    makeSummary ![13, 8, 7, 7, 8, 14, 8, 8, 7, 13, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![14, 8, 7, 7, 8, 14, 8, 8, 7, 13, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] true false true true true,
    makeSummary ![16, 8, 6, 6, 8, 14, 8, 8, 6, 16, 16, 14, 14, 14, 16, 16, 14] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![5, 8, 1, 7, 8, 14, 8, 8, 7, 5, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![1, 8, 5, 7, 8, 14, 8, 8, 7, 1, 13, 14, 14, 14, 13, 13, 14] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true true true true true,
    makeSummary ![14, 8, 7, 7, 8, 14, 8, 8, 7, 13, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![13, 8, 7, 7, 8, 14, 8, 8, 7, 13, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true true true true true,
    makeSummary ![1, 8, 5, 7, 8, 14, 8, 8, 7, 1, 13, 14, 14, 14, 13, 13, 14] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![16, 8, 6, 7, 8, 14, 8, 8, 6, 16, 13, 14, 14, 14, 16, 16, 14] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] true true true true true,
    makeSummary ![13, 8, 7, 6, 8, 14, 8, 8, 6, 13, 16, 14, 14, 14, 16, 16, 14] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![6, 8, 16, 7, 8, 14, 8, 8, 7, 6, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true true true true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, false, true, false, false, false, false, true, true, false, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, false, false, false] true false true true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, true, true, false] true false true true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] ![true, false, true, true, false, false, false, false, true, true, true, false, false, false, false, false, false] true true true true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 8, 8, 6, 12, 12, 10, 15, 15, 12, 12, 15] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false true true true,
    makeSummary ![12, 8, 6, 6, 8, 15, 8, 8, 6, 12, 12, 15, 15, 15, 12, 12, 15] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false true true true,
    makeSummary ![15, 8, 6, 6, 8, 15, 8, 8, 6, 12, 12, 15, 15, 15, 12, 12, 15] ![false, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false true true true,
    makeSummary ![10, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true true true true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 3, 3, 6, 12, 12, 3, 10, 10, 12, 12, 10] ![false, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false true true true,
    makeSummary ![8, 15, 6, 6, 15, 8, 8, 3, 6, 12, 12, 8, 15, 10, 12, 12, 15] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] ![true, false, true, true, false, true, true, false, true, true, true, true, false, true, true, true, false] true false true true true,
    makeSummary ![15, 8, 6, 6, 8, 15, 3, 3, 6, 12, 12, 15, 10, 10, 12, 12, 10] ![false, true, true, true, true, false, false, false, true, false, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false true true true,
    makeSummary ![7, 8, 13, 6, 8, 14, 8, 8, 6, 7, 16, 14, 14, 14, 16, 16, 14] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false true true true,
    makeSummary ![13, 8, 7, 6, 8, 14, 8, 8, 6, 13, 16, 14, 14, 14, 16, 16, 14] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true true true true true,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] true false false true false,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false false true false,
    makeSummary ![15, 6, 8, 3, 6, 12, 6, 6, 3, 15, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false false true false,
    makeSummary ![3, 6, 10, 8, 6, 12, 6, 6, 8, 3, 15, 12, 12, 12, 15, 15, 12] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true true false true false,
    makeSummary ![8, 6, 15, 3, 6, 12, 6, 6, 3, 8, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false false true false,
    makeSummary ![15, 6, 8, 3, 6, 12, 6, 6, 3, 15, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true true false true false,
    makeSummary ![8, 7, 14, 8, 7, 13, 7, 7, 8, 8, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] true true true true false,
    makeSummary ![1, 5, 8, 8, 5, 1, 7, 7, 8, 14, 14, 1, 13, 13, 14, 14, 13] ![false, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false true true false,
    makeSummary ![14, 7, 8, 8, 7, 13, 7, 7, 8, 14, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![13, 7, 8, 8, 7, 13, 7, 7, 8, 14, 14, 13, 13, 13, 14, 14, 13] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![16, 6, 8, 8, 6, 16, 7, 6, 8, 14, 14, 16, 13, 16, 14, 14, 13] ![false, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false true true false,
    makeSummary ![13, 7, 8, 8, 7, 13, 6, 6, 8, 14, 14, 13, 16, 16, 14, 14, 16] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] ![true, false, true, true, false, true, true, true, true, true, true, true, false, false, true, true, false] true false true true false,
    makeSummary ![6, 16, 8, 8, 16, 6, 7, 7, 8, 14, 14, 6, 13, 13, 14, 14, 13] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, true, false, false, true] true false true true false,
    makeSummary ![12, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] ![true, true, false, false, true, true, true, true, false, false, false, true, true, false, false, false, true] true false true true false,
    makeSummary ![15, 6, 8, 8, 6, 12, 6, 6, 8, 15, 15, 12, 12, 12, 15, 15, 12] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false true true false,
    makeSummary ![10, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![12, 6, 3, 3, 6, 12, 6, 6, 3, 10, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![15, 6, 8, 3, 6, 12, 6, 6, 8, 15, 10, 12, 12, 12, 15, 15, 12] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] ![false, true, true, false, true, true, true, true, true, false, true, true, true, true, false, false, true] true true true true false,
    makeSummary ![8, 6, 15, 3, 6, 12, 6, 6, 3, 8, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true true true true false,
    makeSummary ![15, 8, 6, 6, 8, 15, 3, 3, 6, 12, 12, 15, 10, 10, 12, 12, 10] ![false, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false false true true,
    makeSummary ![3, 10, 6, 6, 10, 3, 8, 8, 6, 12, 12, 3, 15, 15, 12, 12, 15] ![false, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] ![true, true, true, true, true, false, true, true, true, true, true, false, false, false, true, true, false] true false false true true,
    makeSummary ![8, 14, 7, 7, 14, 8, 8, 8, 7, 13, 13, 8, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] true false true true true,
    makeSummary ![13, 8, 7, 7, 8, 14, 8, 8, 7, 13, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![16, 8, 6, 7, 8, 14, 8, 8, 7, 16, 13, 14, 14, 14, 13, 13, 14] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![6, 8, 16, 7, 8, 14, 8, 8, 7, 6, 13, 14, 14, 14, 13, 13, 14] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![16, 8, 6, 7, 8, 14, 8, 8, 7, 16, 13, 14, 14, 14, 13, 13, 14] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true true true true true,
    makeSummary ![6, 3, 12, 6, 3, 10, 3, 3, 6, 6, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] ![true, false, true, true, false, false, false, false, true, true, false, false, false, false, true, true, false] true true true true true,
    makeSummary ![12, 3, 6, 6, 3, 10, 3, 3, 6, 12, 12, 10, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![15, 8, 6, 6, 8, 15, 3, 8, 6, 12, 12, 15, 10, 15, 12, 12, 10] ![false, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] ![true, true, true, true, true, false, false, true, true, true, true, false, true, false, true, true, true] true false true true true,
    makeSummary ![8, 15, 6, 6, 15, 8, 3, 3, 6, 12, 12, 8, 10, 10, 12, 12, 10] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] ![true, false, true, true, false, true, false, false, true, true, true, true, true, true, true, true, true] true false true true true,
    makeSummary ![3, 6, 10, 8, 6, 12, 6, 6, 8, 3, 15, 12, 12, 12, 15, 15, 12] ![false, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] ![true, true, true, true, true, true, true, true, true, false, false, true, true, true, false, false, true] true false false true false,
    makeSummary ![10, 6, 3, 8, 6, 12, 6, 6, 8, 10, 15, 12, 12, 12, 15, 15, 12] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] ![true, true, false, true, true, true, true, true, true, true, false, true, true, true, false, false, true] true true false true false,
    makeSummary ![16, 6, 8, 8, 6, 16, 7, 7, 8, 14, 14, 16, 13, 13, 14, 14, 13] ![false, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false true true false,
    makeSummary ![6, 12, 3, 3, 12, 6, 6, 6, 3, 10, 10, 6, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] ![true, true, false, false, true, true, true, true, false, false, false, true, false, true, false, false, false] true false true true false,
    makeSummary ![15, 6, 8, 3, 6, 12, 6, 6, 3, 15, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![true, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![8, 6, 15, 3, 6, 12, 6, 6, 3, 8, 10, 12, 12, 12, 10, 10, 12] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] ![true, true, false, false, true, true, true, true, false, true, true, true, true, true, true, true, true] true false true true false,
    makeSummary ![15, 6, 8, 3, 6, 12, 6, 6, 3, 15, 10, 12, 12, 12, 10, 10, 12] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] ![false, true, true, false, true, true, true, true, false, false, true, true, true, true, true, true, true] true true true true false,
    makeSummary ![15, 8, 6, 6, 8, 15, 3, 3, 6, 12, 12, 15, 10, 10, 12, 12, 10] ![false, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] ![true, true, true, true, true, false, false, false, true, true, true, false, true, true, true, true, true] true false true true true
  ] : Array Summary)[i.val]

private def nextFalse (i : C) : C :=
  (#[1, 3, 5, 7, 9, 11, 13, 15, 17, 19, 21, 23, 25, 27, 29, 7, 31, 33, 35, 37, 39, 41, 43, 44, 46, 48, 50, 52, 54, 56, 58, 60, 62, 63, 65, 67, 69, 70, 72, 74, 72, 21, 77, 78, 23, 81, 82, 84, 85, 87, 82, 90, 91, 93, 95, 97, 99, 100, 101, 35, 31, 104, 105, 33, 108, 110, 108, 35, 112, 41, 37, 114, 115, 117, 118, 120, 122, 123, 124, 125, 126, 128, 50, 131, 133, 135, 137, 139, 137, 142, 143, 52, 146, 147, 149, 150, 152, 147, 155, 156, 157, 58, 159, 160, 161, 62, 162, 163, 164, 21, 159, 166, 167, 168, 169, 72, 171, 172, 74, 175, 177, 175, 180, 77, 182, 183, 184, 84, 81, 187, 188, 190, 188, 84, 192, 85, 193, 194, 196, 197, 199, 201, 202, 203, 204, 205, 207, 97, 209, 211, 212, 214, 216, 214, 219, 220, 99, 222, 223, 110, 224, 104, 225, 226, 108, 228, 224, 112, 225, 114, 230, 231, 117, 232, 233, 234, 236, 230, 237, 238, 236, 239, 124, 240, 126, 241, 242, 243, 244, 50, 241, 246, 247, 248, 137, 250, 251, 139, 254, 256, 254, 259, 142, 261, 262, 263, 149, 146, 266, 268, 266, 149, 150, 270, 271, 273, 274, 276, 278, 279, 280, 281, 282, 284, 160, 162, 163, 63, 285, 286, 177, 171, 287, 288, 175, 290, 180, 292, 172, 294, 183, 190, 296, 187, 188, 297, 296, 192, 193, 299, 300, 196, 301, 302, 303, 305, 299, 306, 307, 305, 308, 203, 309, 205, 310, 311, 312, 97, 310, 314, 315, 214, 317, 318, 216, 321, 323, 321, 325, 219, 326, 327, 222, 328, 329, 228, 123, 232, 233, 331, 332, 333, 331, 334, 335, 336, 242, 337, 338, 256, 250, 339, 340, 254, 342, 259, 344, 251, 346, 262, 268, 348, 266, 349, 348, 270, 351, 352, 273, 353, 354, 355, 357, 351, 358, 357, 280, 359, 360, 284, 362, 292, 290, 363, 364, 294, 366, 297, 202, 301, 302, 369, 370, 371, 369, 372, 373, 374, 311, 375, 376, 323, 317, 377, 378, 321, 379, 325, 318, 327, 328, 373, 105, 333, 382, 383, 336, 382, 384, 344, 342, 385, 386, 346, 387, 349, 279, 353, 354, 390, 391, 392, 364, 393, 184, 371, 395, 374, 395, 396, 379, 397, 398, 383, 335, 386, 263, 400, 392, 400, 397] : Array C)[i.val]

private def nextTrue (i : C) : C :=
  (#[2, 4, 6, 8, 10, 12, 14, 16, 18, 20, 22, 24, 26, 28, 6, 30, 32, 34, 36, 38, 40, 42, 10, 45, 47, 49, 51, 53, 55, 57, 59, 61, 59, 64, 66, 68, 18, 71, 73, 75, 76, 64, 64, 79, 80, 80, 83, 24, 86, 88, 89, 26, 92, 94, 96, 98, 24, 26, 102, 103, 32, 103, 106, 107, 109, 8, 111, 32, 32, 113, 38, 38, 116, 38, 119, 121, 40, 109, 38, 40, 127, 129, 130, 132, 134, 136, 138, 140, 141, 130, 144, 145, 145, 148, 53, 151, 153, 154, 55, 134, 158, 59, 59, 59, 16, 59, 59, 64, 165, 64, 59, 66, 59, 66, 170, 73, 73, 173, 174, 176, 178, 179, 181, 64, 173, 179, 185, 186, 80, 186, 189, 24, 191, 80, 80, 86, 86, 195, 86, 198, 200, 88, 189, 86, 88, 206, 206, 208, 210, 92, 213, 215, 217, 218, 208, 221, 80, 86, 88, 30, 106, 32, 32, 227, 109, 109, 229, 32, 36, 38, 38, 38, 38, 38, 119, 235, 119, 38, 40, 121, 119, 121, 38, 119, 127, 127, 127, 45, 245, 130, 127, 132, 127, 249, 138, 138, 252, 253, 255, 257, 258, 260, 130, 252, 258, 264, 265, 145, 267, 53, 269, 145, 151, 151, 272, 151, 275, 277, 153, 267, 151, 153, 283, 260, 59, 59, 64, 64, 64, 18, 71, 73, 73, 289, 176, 176, 291, 75, 293, 76, 295, 80, 185, 80, 189, 189, 298, 80, 86, 86, 86, 86, 86, 198, 304, 198, 86, 88, 200, 198, 200, 86, 198, 206, 206, 206, 313, 208, 206, 210, 316, 215, 215, 319, 320, 322, 218, 324, 217, 208, 319, 324, 86, 86, 198, 109, 330, 38, 119, 119, 119, 119, 119, 40, 38, 119, 127, 130, 47, 136, 138, 138, 341, 255, 255, 343, 140, 345, 141, 347, 145, 264, 267, 267, 350, 151, 151, 151, 151, 151, 275, 356, 275, 151, 277, 275, 151, 275, 361, 343, 66, 174, 176, 176, 179, 365, 367, 189, 368, 86, 198, 198, 198, 198, 198, 88, 86, 198, 206, 208, 94, 213, 215, 215, 322, 322, 322, 320, 380, 381, 86, 86, 229, 119, 119, 38, 119, 119, 132, 253, 255, 255, 258, 283, 388, 267, 389, 151, 275, 275, 153, 275, 295, 394, 298, 198, 198, 198, 198, 210, 322, 324, 399, 38, 38, 347, 350, 275, 275, 275, 381] : Array C)[i.val]

private def next (i : C) (b : Bool) : C :=
  if b then nextTrue i else nextFalse i

/-- Fieldwise equality makes each certificate check a finite proposition. -/
private def Same (s t : Summary) : Prop :=
  (∀ q, s.run q = t.run q) ∧
  (∀ seen q, s.erase seen q = t.erase seen q) ∧
  s.zero = t.zero ∧ s.first = t.first ∧ s.last = t.last ∧
  s.nonempty = t.nonempty ∧ s.odd = t.odd

private theorem same_eq {s t : Summary} (h : Same s t) : s = t := by
  rcases h with ⟨hr, he, hz, hf, hl, hn, ho⟩
  apply Summary.ext
  · exact funext hr
  · exact funext (fun seen => funext (he seen))
  · exact hz
  · exact hf
  · exact hl
  · exact hn
  · exact ho

private def Good (s : Summary) : Prop :=
  finalState (s.run 0) = !(s.erase false 0) ∧
  (s.nonempty = true → s.first = true → s.last = false →
    finalState (s.run 0) = true → s.odd = false)

private theorem certificate_initial : Same (certificate 0) initial := by
  unfold Same
  decide +kernel

private theorem certificate_closed :
    ∀ (i : C) (b : Bool), Same (prepend b (certificate i))
      (certificate (next i b)) := by
  unfold Same
  decide +kernel

private theorem certificate_good : ∀ i : C, Good (certificate i) := by
  unfold Good
  decide +kernel

private theorem summary_reachable (w : Word) :
    ∃ i : C, summarize w = certificate i := by
  induction w with
  | nil =>
      exact ⟨0, (same_eq certificate_initial).symm⟩
  | cons b w ih =>
      obtain ⟨i, hi⟩ := ih
      refine ⟨next i b, ?_⟩
      change prepend b (summarize w) = certificate (next i b)
      rw [hi]
      exact same_eq (certificate_closed i b)

private theorem summary_good (w : Word) : Good (summarize w) := by
  obtain ⟨i, hi⟩ := summary_reachable w
  rw [hi]
  exact certificate_good i

private theorem summary_run (w : Word) (q : Q) :
    (summarize w).run q = run q w := by
  induction w generalizing q with
  | nil => rfl
  | cons b w ih =>
      change (summarize w).run (delta q b) = run (delta q b) w
      exact ih _

private theorem summary_zero (w : Word) :
    (summarize w).zero = hasZero w := by
  induction w with
  | nil => rfl
  | cons b w ih =>
      change (!b || (summarize w).zero) = (!b || hasZero w)
      rw [ih]

private theorem erase_eq_any (w : Word) (seen : Bool) (q : Q) :
    (summarize w).erase seen q = anyAccepted q (optionsAux seen w) := by
  induction w generalizing seen q with
  | nil => rfl
  | cons b w ih =>
      change
        (((if b then (summarize w).zero else seen) &&
          finalState ((summarize w).run q)) ||
          (summarize w).erase (seen || b) (delta q b)) =
        anyAccepted q
          (if (if b then hasZero w else seen) then
            w :: (optionsAux (seen || b) w).map (fun v => b :: v)
           else (optionsAux (seen || b) w).map (fun v => b :: v))
      rw [summary_zero, summary_run, ih]
      cases h : (if b then hasZero w else seen) <;>
        simp [anyAccepted, List.any_map, Function.comp_def, run]

private theorem any_true_iff {α : Type*} (f : α → Bool) (xs : List α) :
    xs.any f = true ↔ ∃ x, x ∈ xs ∧ f x = true := by
  induction xs with
  | nil => simp
  | cons a xs ih =>
      change (f a || xs.any f) = true ↔
        ∃ x, x ∈ a :: xs ∧ f x = true
      rw [Bool.or_eq_true, ih]
      constructor
      · rintro (ha | ⟨x, hx, hf⟩)
        · exact ⟨a, by simp, ha⟩
        · exact ⟨x, by simp only [List.mem_cons]; exact Or.inr hx, hf⟩
      · rintro ⟨x, hx, hf⟩
        rcases List.mem_cons.mp hx with h | h
        · subst x
          exact Or.inl hf
        · exact Or.inr ⟨x, h, hf⟩

private def accepted (w : Word) : Bool := finalState (run 0 w)

private theorem erase_spec (w : Word) :
    (summarize w).erase false 0 = true ↔
      ∃ v, Move w v ∧ accepted v = true := by
  rw [erase_eq_any]
  exact any_true_iff (fun v => finalState (run 0 v)) (optionsAux false w)

private theorem accepted_summary (w : Word) :
    accepted w = finalState ((summarize w).run 0) := by
  rw [summary_run]
  rfl

private theorem kernel_no_move {w v : Word} (hw : accepted w = true)
    (hm : Move w v) (hv : accepted v = true) : False := by
  have he : (summarize w).erase false 0 = true :=
    (erase_spec w).mpr ⟨v, hm, hv⟩
  have hg := (summary_good w).1
  rw [← accepted_summary, hw, he] at hg
  contradiction

private theorem kernel_complete {w : Word} (hw : accepted w = false) :
    ∃ v, Move w v ∧ accepted v = true := by
  have hg := (summary_good w).1
  rw [← accepted_summary, hw] at hg
  have he : (summarize w).erase false 0 = true := by
    cases h : (summarize w).erase false 0 with
    | false =>
        simp only [h, Bool.not_false] at hg
        cases hg
    | true => rfl
  exact (erase_spec w).mp he

private theorem option_shorter (w : Word) (seen : Bool) (v : Word)
    (hv : v ∈ optionsAux seen w) : v.length < w.length := by
  induction w generalizing seen v with
  | nil => simp [optionsAux] at hv
  | cons b w ih =>
      dsimp only [optionsAux] at hv
      split_ifs at hv with hactive
      · rcases List.mem_cons.mp hv with h | h
        · subst v
          simp
        · obtain ⟨u, hu, heq⟩ := List.mem_map.mp h
          subst v
          exact Nat.succ_lt_succ (ih (seen || b) u hu)
      · obtain ⟨u, hu, heq⟩ := List.mem_map.mp hv
        subst v
        exact Nat.succ_lt_succ (ih (seen || b) u hu)

private theorem move_shorter {w v : Word} (h : Move w v) :
    v.length < w.length := option_shorter w false v h

/-- Standard finite-game outcome derivations: true = losing, false = winning. -/
inductive Outcome : Bool → Word → Prop
  | lose (w : Word) (children : ∀ v, Move w v → Outcome false v) :
      Outcome true w
  | win (w v : Word) (move : Move w v) (child : Outcome true v) :
      Outcome false w

/-- Every actual losing/winning derivation agrees with the certified kernel. -/
private theorem outcome_sound {b : Bool} {w : Word} (h : Outcome b w) :
    accepted w = b := by
  induction h with
  | lose w children ih =>
      cases hw : accepted w with
      | false =>
          obtain ⟨v, hm, hv⟩ := kernel_complete hw
          have hn := ih v hm
          simp_all
      | true => rfl
  | win w v hm child ih =>
      cases hw : accepted w with
      | false => rfl
      | true => exact False.elim (kernel_no_move hw hm ih)

/-- Every position has a finite outcome derivation, by strict length descent. -/
private theorem outcome_exists (w : Word) : Outcome (accepted w) w := by
  have allLengths : ∀ n : Nat, ∀ v : Word, v.length = n → Outcome (accepted v) v := by
    intro n
    induction n using Nat.strong_induction_on with
    | h n ih =>
        intro v hv
        cases ha : accepted v with
        | true =>
            apply Outcome.lose
            intro u hm
            have hlt : u.length < n := by
              rw [← hv]
              exact move_shorter hm
            have hou := ih u.length hlt u rfl
            have hau : accepted u = false := by
              cases hu : accepted u with
              | false => rfl
              | true => exact False.elim (kernel_no_move ha hm hu)
            simpa only [hau] using hou
        | false =>
            obtain ⟨u, hm, hu⟩ := kernel_complete ha
            have hlt : u.length < n := by
              rw [← hv]
              exact move_shorter hm
            have hou := ih u.length hlt u rfl
            exact Outcome.win v u hm (by simpa only [hu] using hou)
  exact allLengths w.length w rfl

/-- The automaton recognizes exactly the losing positions of the word game. -/
private theorem losing_classification (w : Word) :
    Outcome true w ↔ accepted w = true := by
  constructor
  · exact outcome_sound
  · intro h
    simpa only [h] using outcome_exists w

private def firstBit : Word → Bool
  | [] => false
  | b :: _ => b

private def lastBit : Word → Bool
  | [] => false
  | b :: w => if w.isEmpty then b else lastBit w

/-- Empty, or beginning with a row symbol and ending with a column symbol. -/
def Normalized (w : Word) : Prop :=
  w = [] ∨ (firstBit w = true ∧ lastBit w = false)

private def oddLength : Word → Bool
  | [] => false
  | _ :: w => !oddLength w

private theorem summary_nonempty (w : Word) :
    (summarize w).nonempty = !w.isEmpty := by
  cases w <;> rfl

private theorem summary_first (w : Word) :
    (summarize w).first = firstBit w := by
  cases w <;> rfl

private theorem summary_last (w : Word) :
    (summarize w).last = lastBit w := by
  induction w with
  | nil => rfl
  | cons b w ih =>
      change (if (summarize w).nonempty then (summarize w).last else b) =
        lastBit (b :: w)
      rw [summary_nonempty, ih]
      cases w <;> rfl

private theorem summary_odd (w : Word) :
    (summarize w).odd = oddLength w := by
  induction w with
  | nil => rfl
  | cons b w ih =>
      change Bool.not ((summarize w).odd) = Bool.not (oddLength w)
      rw [ih]

private theorem oddLength_false_iff (w : Word) :
    oddLength w = false ↔ w.length % 2 = 0 := by
  induction w with
  | nil => simp [oddLength]
  | cons b w ih =>
      cases h : oddLength w <;>
        simp [oddLength, h] at ih ⊢ <;> omega

private theorem accepted_even {w : Word} (hn : Normalized w)
    (ha : accepted w = true) : w.length % 2 = 0 := by
  rcases hn with h | ⟨hf, hl⟩
  · subst w
    rfl
  · have hne : (summarize w).nonempty = true := by
      cases w with
      | nil => simp [firstBit] at hf
      | cons b w => rfl
    have hf' : (summarize w).first = true := by
      simpa only [summary_first] using hf
    have hl' : (summarize w).last = false := by
      simpa only [summary_last] using hl
    have ha' : finalState ((summarize w).run 0) = true := by
      rw [← accepted_summary]
      exact ha
    have ho := (summary_good w).2 hne hf' hl' ha'
    rw [summary_odd] at ho
    exact (oddLength_false_iff w).mp ho

/-- Number of row symbols in a boundary word. -/
def rows : Word → Nat
  | [] => 0
  | b :: w => rows w + if b then 1 else 0

/-- Number of column symbols in a boundary word. -/
def cols : Word → Nat
  | [] => 0
  | b :: w => cols w + if b then 0 else 1

/-- Absolute difference of row and column counts (Dyson rank). -/
def rank (w : Word) : Nat := (rows w - cols w) + (cols w - rows w)

private theorem rows_add_cols (w : Word) : rows w + cols w = w.length := by
  induction w with
  | nil => rfl
  | cons b w ih =>
      cases b <;> simp [rows, cols] <;> omega

/-- CRIM Conjecture 1 in the normalized boundary-word representation. -/
theorem losing_has_even_rank (w : Word) (hn : Normalized w)
    (hl : Outcome true w) : Even (rank w) := by
  have ha : accepted w = true := outcome_sound hl
  have hp : w.length % 2 = 0 := accepted_even hn ha
  have hc := rows_add_cols w
  unfold rank
  refine ⟨((rows w - cols w) + (cols w - rows w)) / 2, ?_⟩
  omega

end CRIM

-- Audit the assumptions used by the main theorem.
#print axioms CRIM.losing_has_even_rank
