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

axiom exists_universal_of_isTP_connected {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (hG : IsTP G) (hconn : G.Connected) :
    ∃ v : V, ∀ w : V, w ≠ v → G.Adj v w

def shiftApply {V : Type*} [Fintype V] (G : SimpleGraph V) [DecidableRel G.Adj]
    (t : ℝ) (x : V → ℝ) (i : V) : ℝ :=
  t * x i + ∑ j : V, if G.Adj i j then x j else 0

def paste {V : Type*} (s : Set V) [DecidablePred (· ∈ s)]
    (x : s → ℝ) (z : ↥(sᶜ) → ℝ) (i : V) : ℝ :=
  if hi : i ∈ s then x ⟨i, hi⟩ else z ⟨i, hi⟩

lemma sum_split {V : Type*} [Fintype V] (s : Set V) [DecidablePred (· ∈ s)]
    (f : V → ℝ) :
    (∑ i : V, f i) = (∑ i : s, f i) + ∑ i : ↥(sᶜ), f i := by
  rw [← Finset.sum_subtype (Finset.univ.filter (· ∈ s)) (by simp) f]
  rw [← Finset.sum_subtype (Finset.univ.filter (fun x => x ∉ s)) (by simp) f]
  exact (Finset.sum_filter_add_sum_filter_not Finset.univ (· ∈ s) f).symm

lemma shiftApply_paste_left {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (s : Set V) [DecidablePred (· ∈ s)]
    (hcross : ∀ i j, i ∈ s → j ∉ s → ¬G.Adj i j)
    (t : ℝ) (x : s → ℝ) (z : ↥(sᶜ) → ℝ) (i : s) :
    shiftApply G t (paste s x z) i = shiftApply (G.induce s) t x i := by
  unfold shiftApply
  rw [sum_split s]
  have hleft :
      (∑ j : s, if G.Adj (i : V) j then paste s x z j else 0) =
        ∑ j : s, if G.Adj (i : V) j then x j else 0 := by
    apply Finset.sum_congr rfl
    intro j hj
    simp [paste, j.prop]
  have hright :
      (∑ j : ↥(sᶜ), if G.Adj (i : V) j then paste s x z j else 0) = 0 := by
    apply Finset.sum_eq_zero
    intro j hj
    have hjnot : (j : V) ∉ s := j.prop
    simp [hcross i j i.prop hjnot]
  rw [hleft, hright, add_zero]
  simp only [paste, i.prop, dite_true, SimpleGraph.induce_adj]

lemma shiftApply_paste_right {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (s : Set V) [DecidablePred (· ∈ s)]
    (hcross : ∀ i j, i ∈ s → j ∉ s → ¬G.Adj i j)
    (t : ℝ) (x : s → ℝ) (z : ↥(sᶜ) → ℝ) (i : ↥(sᶜ)) :
    shiftApply G t (paste s x z) i = shiftApply (G.induce (sᶜ)) t z i := by
  unfold shiftApply
  rw [sum_split s]
  have hleft :
      (∑ j : s, if G.Adj (i : V) j then paste s x z j else 0) = 0 := by
    apply Finset.sum_eq_zero
    intro j hj
    have hin := hcross j i j.prop i.prop
    rw [if_neg (fun h => hin h.symm)]
  have hright :
      (∑ j : ↥(sᶜ), if G.Adj (i : V) j then paste s x z j else 0) =
        ∑ j : ↥(sᶜ), if G.Adj (i : V) j then z j else 0 := by
    apply Finset.sum_congr rfl
    intro j hj
    have hjnot : (j : V) ∉ s := j.prop
    simp [paste, hjnot]
  rw [hleft, hright, zero_add]
  have hinot : (i : V) ∉ s := i.prop
  simp [paste, hinot]

lemma sum_paste {V : Type*} [Fintype V] (s : Set V) [DecidablePred (· ∈ s)]
    (x : s → ℝ) (z : ↥(sᶜ) → ℝ) :
    (∑ i : V, paste s x z i) = (∑ i : s, x i) + ∑ i : ↥(sᶜ), z i := by
  rw [sum_split s]
  congr 1
  · apply Finset.sum_congr rfl
    intro i hi
    simp [paste, i.prop]
  · apply Finset.sum_congr rfl
    intro i hi
    have hinot : (i : V) ∉ s := i.prop
    simp [paste, hinot]

def KernelTrivial {V : Type*} [Fintype V] (G : SimpleGraph V) [DecidableRel G.Adj]
    (t : ℝ) : Prop :=
  ∀ x : V → ℝ, (∀ i, shiftApply G t x i = 0) → x = 0

def IsResponse {V : Type*} [Fintype V] (G : SimpleGraph V) [DecidableRel G.Adj]
    (t : ℝ) (x : V → ℝ) : Prop :=
  ∀ i, shiftApply G t x i = 1

lemma paste_restrict {V : Type*} (s : Set V) [DecidablePred (· ∈ s)]
    (x : V → ℝ) :
    paste s (fun i : s => x i) (fun i : ↥(sᶜ) => x i) = x := by
  funext i
  by_cases hi : i ∈ s
  · simp [paste, hi]
  · simp [paste, hi]

axiom kernelTrivial_of_cut {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (s : Set V) [DecidablePred (· ∈ s)]
    (hcross : ∀ i j, i ∈ s → j ∉ s → ¬G.Adj i j) (t : ℝ)
    (hs : KernelTrivial (G.induce s) t) (ht : KernelTrivial (G.induce (sᶜ)) t) :
    KernelTrivial G t


theorem response_paste_of_cut {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (s : Set V) [DecidablePred (· ∈ s)]
    (hcross : ∀ i j, i ∈ s → j ∉ s → ¬G.Adj i j) (t : ℝ)
    {xs : s → ℝ} {xt : ↥(sᶜ) → ℝ}
    (hs : IsResponse (G.induce s) t xs) (ht : IsResponse (G.induce (sᶜ)) t xt) :
    IsResponse G t (paste s xs xt) := by
  -- Insert proof here.
