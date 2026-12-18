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

set_option maxHeartbeats 1000001

noncomputable section

abbrev F₂ := ZMod 2
abbrev BVec (k : ℕ) := Fin k → F₂

open scoped BigOperators

axiom linear_apply_eq_dot {k : ℕ} (g : BVec k →ₗ[F₂] F₂) :
    ∃ x : BVec k, ∀ y, g y = dotProduct x y

axiom exists_dot_eq_of_linearIndependent {k : ℕ} {ι : Type*}
    {v : ι → BVec k} (hv : LinearIndependent F₂ v) (c : ι → F₂) :
    ∃ x : BVec k, ∀ i, dotProduct x (v i) = c i

def dotLinear {k : ℕ} (y : BVec k) : BVec k →ₗ[F₂] F₂ where
  toFun x := dotProduct x y
  map_add' x z := by simp
  map_smul' a x := by
    simp [dotProduct, Finset.mul_sum, mul_assoc]

axiom avoid_card_bound {d r j : ℕ} (hd : 0 < d) (h : r + j ≤ d) :
    j * 2 ^ (d - 1) < 2 ^ (2 * d - r)


theorem exists_dot_eq_not_mem_spans
    {d : ℕ} {ι J : Type*} [Fintype ι] [Fintype J]
    {v : ι → BVec (2 * d)} (hv : LinearIndependent F₂ v) (c : ι → F₂)
    (W : J → Submodule F₂ (BVec (2 * d)))
    (hcount : Fintype.card ι + Fintype.card J ≤ d)
    (hdim : ∀ j, Module.finrank F₂ (W j) ≤ d - 1) :
    ∃ x : BVec (2 * d), (∀ i, dotProduct x (v i) = c i) ∧ ∀ j, x ∉ W j := by
  -- Insert proof here.
