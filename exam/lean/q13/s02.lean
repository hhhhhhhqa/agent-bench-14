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


theorem exists_dot_eq_of_linearIndependent {k : ℕ} {ι : Type*}
    {v : ι → BVec k} (hv : LinearIndependent F₂ v) (c : ι → F₂) :
    ∃ x : BVec k, ∀ i, dotProduct x (v i) = c i := by
  -- Insert proof here.
