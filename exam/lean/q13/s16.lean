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

axiom exists_dot_eq_not_mem_spans
    {d : ℕ} {ι J : Type*} [Fintype ι] [Fintype J]
    {v : ι → BVec (2 * d)} (hv : LinearIndependent F₂ v) (c : ι → F₂)
    (W : J → Submodule F₂ (BVec (2 * d)))
    (hcount : Fintype.card ι + Fintype.card J ≤ d)
    (hdim : ∀ j, Module.finrank F₂ (W j) ≤ d - 1) :
    ∃ x : BVec (2 * d), (∀ i, dotProduct x (v i) = c i) ∧ ∀ j, x ∉ W j

def GoodGram {V : Type*} (G : SimpleGraph V) (b : V → V → F₂)
    (S : Finset V) (f : V → BVec k) : Prop :=
  (∀ ⦃v w⦄, v ∈ S → w ∈ S → G.Adj v w → dotProduct (f v) (f w) = b v w) ∧
    ∀ u, u ∉ S → LinearIndepOn F₂ f {w | w ∈ S ∧ G.Adj u w}

lemma finrank_span_image_eq_card {K ι M : Type*} [DivisionRing K]
    [AddCommGroup M] [Module K M] {f : ι → M} {s : Set ι} [Fintype s]
    (h : LinearIndepOn K f s) :
    Module.finrank K (Submodule.span K (f '' s)) = Fintype.card s := by
  have heq : f '' s = Set.range (fun x : s => f x.1) := by
    ext y
    simp
  rw [heq]
  exact finrank_span_eq_card h

lemma natCard_set_eq_ncard {α : Type*} [Finite α] (s : Set α) :
    Nat.card s = s.ncard :=
  (Set.ncard_univ s).symm.trans (Set.ncard_coe s)

axiom split_neighbors_ncard {V : Type*} [Fintype V] [DecidableEq V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (S : Finset V) (v : V) :
    ({w : V | w ∈ S ∧ G.Adj v w} : Set V).ncard +
        ({w : V | w ∉ S ∧ G.Adj v w} : Set V).ncard = G.degree v

axiom exists_bounded_degree_gram {V : Type*} [Fintype V]
    (G : SimpleGraph V) [DecidableRel G.Adj] (b : V → V → F₂)
    (hb : ∀ ⦃v w⦄, G.Adj v w → b v w = b w v) (d : ℕ)
    (hdeg : ∀ v, G.degree v ≤ d) :
    ∃ f : V → BVec (2 * d), ∀ ⦃v w⦄, G.Adj v w →
      dotProduct (f v) (f w) = b v w

noncomputable def propBit (P : Prop) : F₂ := by
  classical
  exact if P then 1 else 0

noncomputable def edgeBit {V : Type*} (X : Set V) (v w : V) : F₂ :=
  propBit (v ∈ X) * propBit (w ∈ X)

noncomputable def flipSum {V : Type*} (L : List (Set V)) (v w : V) : F₂ :=
  (L.map fun X => edgeBit X v w).sum

lemma zmod_two_eq_zero_or_one (a : F₂) : a = 0 ∨ a = 1 := by
  have hval : a.val = 0 ∨ a.val = 1 := by
    have := a.val_lt
    omega
  rcases hval with hval | hval
  · left
    rw [← a.natCast_zmod_val, hval]
    simp
  · right
    rw [← a.natCast_zmod_val, hval]
    simp

lemma propBit_eq_self (a : F₂) : propBit (a = 1) = a := by
  rcases zmod_two_eq_zero_or_one a with rfl | rfl <;> simp [propBit]

axiom flipSum_coordinate_sets {V : Type*} {k : ℕ} (f : V → BVec k) (v w : V) :
    flipSum (List.ofFn fun i : Fin k => {x : V | f x i = 1}) v w =
      dotProduct (f v) (f w)

lemma edgeBit_sdiff_singleton {V : Type*} (X : Set V) {x v w : V}
    (hv : v ≠ x) (hw : w ≠ x) :
    edgeBit (X \ {x}) v w = edgeBit X v w := by
  classical
  simp [edgeBit, propBit, hv, hw]

axiom flipSum_map_sdiff_singleton {V : Type*} (L : List (Set V)) {x v w : V}
    (hv : v ≠ x) (hw : w ≠ x) :
    flipSum (L.map fun X => X \ {x}) v w = flipSum L v w

lemma flipSum_map_sdiff_singleton_left {V : Type*} (L : List (Set V)) (x w : V) :
    flipSum (L.map fun X => X \ {x}) x w = 0 := by
  induction L with
  | nil => rfl
  | cons X L ih =>
      change edgeBit (X \ {x}) x w + flipSum (L.map fun X => X \ {x}) x w = 0
      simp [edgeBit, propBit, ih]

lemma flipSum_map_sdiff_singleton_right {V : Type*} (L : List (Set V)) (v x : V) :
    flipSum (L.map fun X => X \ {x}) v x = 0 := by
  rw [show flipSum (L.map fun X => X \ {x}) v x =
    flipSum (L.map fun X => X \ {x}) x v by
      induction L with
      | nil => rfl
      | cons X L ih =>
          change edgeBit (X \ {x}) v x + flipSum (L.map fun X => X \ {x}) v x =
            edgeBit (X \ {x}) x v + flipSum (L.map fun X => X \ {x}) x v
          rw [ih]
          simp [edgeBit, mul_comm]]
  exact flipSum_map_sdiff_singleton_left L x v

lemma edgeBit_comm {V : Type*} (X : Set V) (v w : V) :
    edgeBit X v w = edgeBit X w v := by
  simp [edgeBit, mul_comm]

axiom one_add_two_sqrt_sub_le {m d : ℕ} (hdm : d ≤ m)
    (hsd : Real.sqrt (m : ℝ) < (d : ℝ)) :
    1 + 2 * Real.sqrt ((m - d : ℕ) : ℝ) ≤ 2 * Real.sqrt (m : ℝ)

axiom exists_inversion_list {V : Type*} [Fintype V] (G : SimpleGraph V)
    (b : V → V → F₂) (hb : ∀ ⦃v w⦄, G.Adj v w → b v w = b w v) :
    ∃ L : List (Set V),
      (L.length : ℝ) ≤ 2 * Real.sqrt (Nat.card G.edgeSet : ℝ) ∧
        ∀ ⦃v w⦄, G.Adj v w → flipSum L v w = b v w

abbrev GraphOrient {V : Type*} (G : SimpleGraph V) :=
  { O : V → V → Prop //
    (∀ ⦃v w : V⦄, O v w → G.Adj v w) ∧
      (∀ ⦃v w : V⦄, G.Adj v w → (O v w ↔ ¬ O w v)) }

abbrev graphInvRel {V : Type*} (G : SimpleGraph V) :
    GraphOrient G → GraphOrient G → Prop := fun O₁ O₂ =>
  ∃ X : Set V, ∀ v w : V,
    O₂.1 v w ↔
      ((v ∈ X ∧ w ∈ X ∧ O₁.1 w v) ∨
        (¬ (v ∈ X ∧ w ∈ X) ∧ O₁.1 v w))

noncomputable def invertOrientation {V : Type*} (G : SimpleGraph V)
    (O : GraphOrient G) (X : Set V) : GraphOrient G := by
  classical
  refine ⟨fun v w =>
    (v ∈ X ∧ w ∈ X ∧ O.1 w v) ∨
      (¬(v ∈ X ∧ w ∈ X) ∧ O.1 v w), ?_, ?_⟩
  · intro v w h
    rcases h with h | h
    · exact (O.2.1 h.2.2).symm
    · exact O.2.1 h.2
  · intro v w hvw
    by_cases hv : v ∈ X <;> by_cases hw : w ∈ X
    · simpa [hv, hw] using O.2.2 hvw.symm
    · simpa [hv, hw] using O.2.2 hvw
    · simpa [hv, hw] using O.2.2 hvw
    · simpa [hv, hw] using O.2.2 hvw

lemma invertOrientation_rel {V : Type*} (G : SimpleGraph V)
    (O : GraphOrient G) (X : Set V) :
    graphInvRel G O (invertOrientation G O X) :=
  ⟨X, fun _ _ => Iff.rfl⟩

axiom invertOrientation_bit {V : Type*} (G : SimpleGraph V)
    (O : GraphOrient G) (X : Set V) {v w : V} (hvw : G.Adj v w) :
    propBit ((invertOrientation G O X).1 v w) =
      propBit (O.1 v w) + edgeBit X v w

def applyInversions {V : Type*} (G : SimpleGraph V) :
    GraphOrient G → List (Set V) → GraphOrient G
  | O, [] => O
  | O, X :: L => applyInversions G (invertOrientation G O X) L

axiom applyInversions_bit {V : Type*} (G : SimpleGraph V)
    (O : GraphOrient G) (L : List (Set V)) {v w : V} (hvw : G.Adj v w) :
    propBit ((applyInversions G O L).1 v w) =
      propBit (O.1 v w) + flipSum L v w

lemma propBit_injective {P Q : Prop} (h : propBit P = propBit Q) : P ↔ Q := by
  classical
  by_cases hP : P <;> by_cases hQ : Q <;> simp [propBit, hP, hQ] at h ⊢

def orientationDiffBit {V : Type*} {G : SimpleGraph V}
    (O₁ O₂ : GraphOrient G) (v w : V) : F₂ :=
  propBit (O₁.1 v w) + propBit (O₂.1 v w)

lemma orientationDiffBit_comm {V : Type*} {G : SimpleGraph V}
    (O₁ O₂ : GraphOrient G) {v w : V} (hvw : G.Adj v w) :
    orientationDiffBit O₁ O₂ v w = orientationDiffBit O₁ O₂ w v := by
  have h₁' := O₁.2.2 hvw.symm
  have h₂' := O₂.2.2 hvw.symm
  by_cases hO₁ : O₁.1 v w <;> by_cases hO₂ : O₂.1 v w
  all_goals
    simp [orientationDiffBit, propBit, hO₁, hO₂, h₁', h₂', ZModModule.add_self]

axiom applyInversions_eq_of_flipSum {V : Type*} (G : SimpleGraph V)
    (O₁ O₂ : GraphOrient G) (L : List (Set V))
    (hL : ∀ ⦃v w⦄, G.Adj v w →
      flipSum L v w = orientationDiffBit O₁ O₂ v w) :
    applyInversions G O₁ L = O₂

abbrev graphInversionGraph {V : Type*} (G : SimpleGraph V) :
    SimpleGraph (GraphOrient G) :=
  SimpleGraph.fromRel (graphInvRel G)

axiom graphInversionGraph_adj_invert {V : Type*} (G : SimpleGraph V)
    (O : GraphOrient G) (X : Set V) (hne : O ≠ invertOrientation G O X) :
    (graphInversionGraph G).Adj O (invertOrientation G O X)

lemma cast_walk_start {V : Type*} {G : SimpleGraph V} {u v w : V}
    (h : u = v) (p : G.Walk v w) :
    ∃ q : G.Walk u w, q.length = p.length := by
  subst v
  exact ⟨p, rfl⟩

lemma cast_walk_end {V : Type*} {G : SimpleGraph V} {u v w : V}
    (h : v = w) (p : G.Walk u v) :
    ∃ q : G.Walk u w, q.length = p.length := by
  subst w
  exact ⟨p, rfl⟩

axiom exists_walk_applyInversions {V : Type*} (G : SimpleGraph V)
    (O : GraphOrient G) (L : List (Set V)) :
    ∃ p : (graphInversionGraph G).Walk O (applyInversions G O L),
      p.length ≤ L.length


theorem inversionGraph_diameter_bound {V : Type*} [Fintype V] (G : SimpleGraph V) :
    let Orient :=
      { O : V → V → Prop //
        (∀ ⦃v w : V⦄, O v w → G.Adj v w) ∧
          (∀ ⦃v w : V⦄, G.Adj v w → (O v w ↔ ¬ O w v)) }
    let invRel : Orient → Orient → Prop := fun O₁ O₂ =>
      ∃ X : Set V, ∀ v w : V,
        O₂.1 v w ↔
          ((v ∈ X ∧ w ∈ X ∧ O₁.1 w v) ∨
            (¬ (v ∈ X ∧ w ∈ X) ∧ O₁.1 v w))
    let IG : SimpleGraph Orient := SimpleGraph.fromRel invRel
    ∀ O₁ O₂ : Orient,
      (IG.dist O₁ O₂ : ℝ) ≤ 2 * Real.sqrt (Nat.card G.edgeSet : ℝ) := by
  -- Insert proof here.
