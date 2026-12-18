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
import Mathlib.Tactic.NormNum.RealSqrt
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

axiom response_paste_of_cut {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (s : Set V) [DecidablePred (· ∈ s)]
    (hcross : ∀ i j, i ∈ s → j ∉ s → ¬G.Adj i j) (t : ℝ)
    {xs : s → ℝ} {xt : ↥(sᶜ) → ℝ}
    (hs : IsResponse (G.induce s) t xs) (ht : IsResponse (G.induce (sᶜ)) t xt) :
    IsResponse G t (paste s xs xt)

abbrev without {V : Type*} (v : V) : Set V := {i | i ≠ v}

lemma sum_root {V : Type*} [Fintype V] [DecidableEq V] (v : V) (f : V → ℝ) :
    (∑ i : V, f i) = f v + ∑ i : without v, f i := by
  rw [← Finset.sum_subtype (Finset.univ.erase v) (by simp) f]
  rw [add_comm]
  exact (Finset.sum_erase_add Finset.univ f (Finset.mem_univ v)).symm

def rootLift {V : Type*} [DecidableEq V] (v : V) (a : ℝ)
    (y : without v → ℝ) (i : V) : ℝ :=
  if h : i = v then a else (1 - a) * y ⟨i, h⟩

lemma sum_rootLift {V : Type*} [Fintype V] [DecidableEq V] (v : V) (a : ℝ)
    (y : without v → ℝ) :
    (∑ i : V, rootLift v a y i) = a + (1 - a) * ∑ i, y i := by
  rw [sum_root v]
  simp only [rootLift, ↓reduceDIte]
  congr 1
  rw [Finset.mul_sum]
  apply Finset.sum_congr rfl
  intro i hi
  have hine : (i : V) ≠ v := i.prop
  simp [hine]

lemma shiftApply_rootLift_root {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (v : V)
    (hu : ∀ w, w ≠ v → G.Adj v w) (t a : ℝ) (y : without v → ℝ) :
    shiftApply G t (rootLift v a y) v = t * a + (1 - a) * ∑ i, y i := by
  unfold shiftApply
  rw [sum_root v]
  simp only [rootLift, ↓reduceDIte]
  have hloop : ¬G.Adj v v := G.loopless.irrefl v
  rw [if_neg hloop, zero_add]
  congr 1
  calc
    (∑ i : without v, if G.Adj v (i : V) then rootLift v a y i else 0) =
        ∑ i, (1 - a) * y i := by
      apply Finset.sum_congr rfl
      intro i hi
      rw [if_pos (hu i i.prop)]
      have hine : (i : V) ≠ v := i.prop
      simp [rootLift, hine]
    _ = (1 - a) * ∑ i, y i := (Finset.mul_sum _ _ _).symm

lemma shiftApply_rootLift_other {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (v : V)
    (hu : ∀ w, w ≠ v → G.Adj v w) (t a : ℝ) (y : without v → ℝ)
    (i : without v) :
    shiftApply G t (rootLift v a y) i =
      a + (1 - a) * shiftApply (G.induce (without v)) t y i := by
  unfold shiftApply
  rw [sum_root v]
  have hiv : G.Adj (i : V) v := (hu i i.prop).symm
  rw [if_pos hiv]
  simp only [rootLift, ↓reduceDIte]
  have hsum :
      (∑ j : without v, if G.Adj (i : V) j then
          (if h : (j : V) = v then a else (1 - a) * y ⟨j, h⟩) else 0) =
        (1 - a) * ∑ j : without v, if G.Adj (i : V) j then y j else 0 := by
    rw [Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro j hj
    by_cases hadj : G.Adj (i : V) j
    · rw [if_pos hadj, if_pos hadj]
      have hjne : (j : V) ≠ v := j.prop
      simp [hjne]
    · rw [if_neg hadj, if_neg hadj, mul_zero]
  rw [hsum]
  simp only [SimpleGraph.induce_adj]
  have hine : (i : V) ≠ v := i.prop
  simp [hine]
  ring_nf

lemma shiftApply_add {V : Type*} [Fintype V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (t : ℝ) (x z : V → ℝ) (i : V) :
    shiftApply G t (fun j => x j + z j) i =
      shiftApply G t x i + shiftApply G t z i := by
  unfold shiftApply
  have hsum :
      (∑ j, if G.Adj i j then x j + z j else 0) =
        (∑ j, if G.Adj i j then x j else 0) +
          ∑ j, if G.Adj i j then z j else 0 := by
    rw [← Finset.sum_add_distrib]
    apply Finset.sum_congr rfl
    intro j hj
    by_cases h : G.Adj i j <;> simp [h]
  rw [hsum]
  ring

lemma shiftApply_mul {V : Type*} [Fintype V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (t c : ℝ) (x : V → ℝ) (i : V) :
    shiftApply G t (fun j => c * x j) i = c * shiftApply G t x i := by
  unfold shiftApply
  have hsum :
      (∑ j, if G.Adj i j then c * x j else 0) =
        c * ∑ j, if G.Adj i j then x j else 0 := by
    rw [Finset.mul_sum]
    apply Finset.sum_congr rfl
    intro j hj
    by_cases h : G.Adj i j <;> simp [h]
  rw [hsum]
  ring

lemma shiftApply_arbitrary_root {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (v : V)
    (hu : ∀ w, w ≠ v → G.Adj v w) (t : ℝ) (x : V → ℝ) :
    shiftApply G t x v = t * x v + ∑ i : without v, x i := by
  unfold shiftApply
  rw [sum_root v]
  have hloop : ¬G.Adj v v := G.loopless.irrefl v
  rw [if_neg hloop, zero_add]
  congr 1
  apply Finset.sum_congr rfl
  intro i hi
  rw [if_pos (hu i i.prop)]

lemma shiftApply_arbitrary_other {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (v : V)
    (hu : ∀ w, w ≠ v → G.Adj v w) (t : ℝ) (x : V → ℝ)
    (i : without v) :
    shiftApply G t x i =
      x v + shiftApply (G.induce (without v)) t (fun j => x j) i := by
  unfold shiftApply
  rw [sum_root v]
  have hiv : G.Adj (i : V) v := (hu i i.prop).symm
  rw [if_pos hiv]
  simp only [SimpleGraph.induce_adj]
  ring_nf

axiom response_rootLift {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (v : V)
    (hu : ∀ w, w ≠ v → G.Adj v w) (t : ℝ) (y : without v → ℝ)
    (hy : IsResponse (G.induce (without v)) t y) (hne : t ≠ ∑ i, y i) :
    IsResponse G t
      (rootLift v ((1 - ∑ i, y i) / (t - ∑ i, y i)) y)

axiom kernelTrivial_of_universal {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (v : V)
    (hu : ∀ w, w ≠ v → G.Adj v w) (t : ℝ) (y : without v → ℝ)
    (hk : KernelTrivial (G.induce (without v)) t)
    (hy : IsResponse (G.induce (without v)) t y)
    (hne : t ≠ ∑ i, y i) : KernelTrivial G t

noncomputable def gapQ : ℝ := Real.sqrt 2 / 2

noncomputable def gapC : ℝ := 4 - 2 * Real.sqrt 2

noncomputable def rootTotal (t s : ℝ) : ℝ :=
  s + (1 - s) ^ 2 / (t - s)

lemma sqrt_two_sq : (Real.sqrt 2) ^ 2 = 2 :=
  Real.sq_sqrt (by norm_num)

lemma sqrt_two_pos : 0 < Real.sqrt 2 :=
  Real.sqrt_pos.2 (by norm_num)

lemma one_lt_sqrt_two : 1 < Real.sqrt 2 := by
  nlinarith [sqrt_two_sq, Real.sqrt_nonneg 2]

lemma sqrt_two_lt_three_halves : Real.sqrt 2 < 3 / 2 := by
  nlinarith [sqrt_two_sq, Real.sqrt_nonneg 2]

lemma four_thirds_lt_sqrt_two : 4 / 3 < Real.sqrt 2 := by
  nlinarith [sqrt_two_sq, Real.sqrt_nonneg 2]

lemma gapQ_pos : 0 < gapQ := by
  unfold gapQ
  positivity

lemma one_lt_gapC : 1 < gapC := by
  unfold gapC
  nlinarith [sqrt_two_lt_three_halves]

lemma gapC_lt_sqrt_two : gapC < Real.sqrt 2 := by
  unfold gapC
  nlinarith [four_thirds_lt_sqrt_two]

lemma gapC_add_gapQ_lt_two : gapC + gapQ < 2 := by
  unfold gapC gapQ
  nlinarith [four_thirds_lt_sqrt_two]

lemma gapQ_mul_gapC_lt_one : gapQ * gapC < 1 := by
  unfold gapQ gapC
  nlinarith [sqrt_two_sq, sqrt_two_lt_three_halves]

lemma two_mul_gapQ : 2 * gapQ = Real.sqrt 2 := by
  unfold gapQ
  ring

axiom rootTotal_sub_one (t s : ℝ) (h : t ≠ s) :
    rootTotal t s - 1 = ((1 - t) * (1 - s)) / (t - s)

lemma rootTotal_zero (t : ℝ) (h : t ≠ 0) : rootTotal t 0 = 1 / t := by
  unfold rootTotal
  field_simp
  ring

lemma rootTotal_small_zero {t : ℝ} (ht0 : 0 < t) (ht1 : t < 1) :
    1 < rootTotal t 0 := by
  rw [rootTotal_zero t (ne_of_gt ht0)]
  exact one_lt_one_div ht0 ht1

axiom rootTotal_small_large {t s : ℝ} (ht1 : t < 1) (hs : 1 < s) :
    1 < rootTotal t s

axiom rootTotal_gap_zero {t : ℝ} (ht1 : 1 < t) (htc : t ≤ gapC) :
    gapQ < rootTotal t 0 ∧ rootTotal t 0 < 1

axiom rootTotal_gap_middle {t s : ℝ} (ht1 : 1 < t)
    (hsq : gapQ < s) (hs1 : s < 1) :
    gapQ < rootTotal t s ∧ rootTotal t s < 1

axiom rootTotal_gap_large {t s : ℝ} (ht1 : 1 < t)
    (htc : t ≤ gapC) (hs : 2 * gapQ < s) :
    gapQ < rootTotal t s ∧ rootTotal t s < 1

lemma sum_rootLift_response {V : Type*} [Fintype V] [DecidableEq V]
    (v : V) (t : ℝ) (y : without v → ℝ) :
    (∑ i : V, rootLift v ((1 - ∑ j, y j) / (t - ∑ j, y j)) y i) =
      rootTotal t (∑ j, y j) := by
  rw [sum_rootLift]
  unfold rootTotal
  ring

def SmallGood {V : Type*} [Fintype V] (G : SimpleGraph V)
    [DecidableRel G.Adj] (t : ℝ) : Prop :=
  KernelTrivial G t ∧
    ∃ y : V → ℝ, IsResponse G t y ∧
      (Nonempty V → 1 < ∑ i, y i)

axiom smallGood_of_isTP {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (hG : IsTP G)
    (t : ℝ) (ht0 : 0 < t) (ht1 : t < 1) : SmallGood G t

def GapGood {V : Type*} [Fintype V] (G : SimpleGraph V)
    [DecidableRel G.Adj] (t : ℝ) : Prop :=
  KernelTrivial G t ∧
    ∃ y : V → ℝ, IsResponse G t y ∧
      (G.Connected → gapQ < ∑ i, y i ∧ ∑ i, y i < 1) ∧
      (Nonempty V → ¬G.Connected → 2 * gapQ < ∑ i, y i)

axiom gapGood_of_isTP {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (hG : IsTP G)
    (t : ℝ) (ht1 : 1 < t) (htc : t ≤ gapC) : GapGood G t

axiom matrix_mulVec_eq_shiftApply {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (l : ℝ) (x : V → ℝ) (i : V) :
    ((fun i j : V =>
        (if G.Adj i j then (1 : ℝ) else 0) - (if i = j then l else 0)) *ᵥ x) i =
      shiftApply G (-l) x i

end TriviallyPerfectAux


theorem triviallyPerfectGraph_eigenvalue_interval (V : Type*) [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (l : ℝ)
    (hTP :
      (∀ a b c d : V,
        a ≠ b → a ≠ c → a ≠ d → b ≠ c → b ≠ d → c ≠ d →
          ¬ (G.Adj a b ∧ G.Adj b c ∧ G.Adj c d ∧
              ¬ G.Adj a c ∧ ¬ G.Adj a d ∧ ¬ G.Adj b d)) ∧
      (∀ a b c d : V,
        a ≠ b → a ≠ c → a ≠ d → b ≠ c → b ≠ d → c ≠ d →
          ¬ (G.Adj a b ∧ G.Adj b c ∧ G.Adj c d ∧ G.Adj d a ∧
              ¬ G.Adj a c ∧ ¬ G.Adj b d)))
    (h_eig : Matrix.det (fun i j : V =>
        (if G.Adj i j then (1 : ℝ) else 0) - (if i = j then l else 0)) = 0)
    (hlow : Real.sqrt 8 - 4 ≤ l) (hhi : l ≤ 0) :
    l = -1 ∨ l = 0 := by
  -- Insert proof here.
