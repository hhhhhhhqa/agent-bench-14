import Mathlib.Combinatorics.SimpleGraph.Metric
import Mathlib.Combinatorics.SimpleGraph.Finite
import Mathlib.LinearAlgebra.Matrix.ToLinearEquiv
import Mathlib.LinearAlgebra.FiniteDimensional.Lemmas
import Mathlib.LinearAlgebra.Basis.VectorSpace
import Mathlib.FieldTheory.Finite.Basic
import Mathlib.Data.Set.Card.Arithmetic
import Mathlib.Analysis.Real.Sqrt
import Mathlib.Tactic.Linarith
import Mathlib.Tactic.Ring
import Mathlib.Tactic.NormNum
import Mathlib.Tactic.FieldSimp
import Mathlib.Tactic.Positivity
import Mathlib.Tactic.Push
import Mathlib.Tactic.GCongr
import Mathlib.Tactic.Tauto
import Mathlib.Tactic.Convert
set_option maxHeartbeats 2000000

open scoped BigOperators Matrix

namespace TriviallyPerfectAux

def IsTP {V : Type*} (G : SimpleGraph V) : Prop :=
  (∀ a b c d : V,
      a ≠ b → a ≠ c → a ≠ d → b ≠ c → b ≠ d → c ≠ d →
        ¬ (G.Adj a b ∧ G.Adj b c ∧ G.Adj c d ∧
            ¬ G.Adj a c ∧ ¬ G.Adj a d ∧ ¬ G.Adj b d)) ∧
    (∀ a b c d : V,
      a ≠ b → a ≠ c → a ≠ d → b ≠ c → b ≠ d → c ≠ d →
        ¬ (G.Adj a b ∧ G.Adj b c ∧ G.Adj c d ∧ G.Adj d a ∧
            ¬ G.Adj a c ∧ ¬ G.Adj b d))

axiom IsTP.induce {V : Type*} {G : SimpleGraph V} (hG : IsTP G) (s : Set V) :
    IsTP (G.induce s)

axiom dist_le_two_of_isTP {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (hG : IsTP G) (hconn : G.Connected)
    (u v : V) : G.dist u v ≤ 2


theorem exists_universal_of_isTP_connected {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (hG : IsTP G) (hconn : G.Connected) :
    ∃ v : V, ∀ w : V, w ≠ v → G.Adj v w := by
  -- Insert proof here.
