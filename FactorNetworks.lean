import Mathlib

/-!
# Centrality in partial-correlation networks of multi-factor models

**Part 1** (graph theory). A *block-product network* is a complete weighted graph whose edge
weights factor as `w i j = κ (blk i) (blk j) · v i · v j` for a block assignment `blk`, positive
symmetric block coupling `κ` and positive node factors `v`. Distances are `1 / w`. Then:
* `not_on_shortest_walk`: a node that is not a maximum of `v` within its block is never an
  interior vertex of a shortest walk, so its betweenness is zero. Only block maxima
  ("community hubs") can have positive betweenness.
* `strength_lt`, `bridge_lt`, `farness_lt`: within a block, strength, bridge strength (the
  summed weight to other blocks) and closeness are all strictly increasing in `v`.

**Part 2** (psychometrics). In a factor model with simple structure (each item loads on exactly
one factor) and arbitrarily correlated factors, the population partial-correlation network is
block-product: `ρ i j = N (blk i) (blk j) · w i · w j` (`pcor_eq`). Here `N` solves
`(Φ D + 1) N = Φ` (that is, `N = (Φ⁻¹ + D)⁻¹`), and within a factor `w` is strictly increasing
in the item's loading (`w_lt_iff`). So within each factor, strength, bridge strength and
closeness rank items exactly by loading, and only each factor's best item can have nonzero
betweenness (`model_*` theorems).
-/

open Finset
open scoped Matrix

set_option linter.unusedSectionVars false

namespace FactorNetworks

/-! ## Part 1: block-product networks -/

/-- A complete weighted graph with block-product edge weights `κ (blk i) (blk j) * v i * v j`. -/
structure BlockNet (ι β : Type*) where
  blk : ι → β
  κ : β → β → ℝ
  v : ι → ℝ
  κ_pos : ∀ a b, 0 < κ a b
  κ_symm : ∀ a b, κ a b = κ b a
  v_pos : ∀ i, 0 < v i

namespace BlockNet

variable {ι β : Type*} (G : BlockNet ι β)

/-- Edge weight. -/
def wt (i j : ι) : ℝ := G.κ (G.blk i) (G.blk j) * G.v i * G.v j

/-- Edge length: reciprocal weight. -/
noncomputable def len (i j : ι) : ℝ := 1 / G.wt i j

/-- Length of the walk `x → l₁ → ⋯ → lₖ → y`; `l` lists the interior vertices. -/
noncomputable def walkLen : ι → List ι → ι → ℝ
  | x, [], y => G.len x y
  | x, m :: l, y => G.len x m + walkLen m l y

lemma wt_pos (i j : ι) : 0 < G.wt i j := by
  unfold wt; have := G.κ_pos (G.blk i) (G.blk j); have := G.v_pos i; have := G.v_pos j
  positivity

lemma wt_comm (i j : ι) : G.wt i j = G.wt j i := by
  unfold wt; rw [G.κ_symm]; ring

lemma len_pos (i j : ι) : 0 < G.len i j := by unfold len; have := G.wt_pos i j; positivity

lemma len_comm (i j : ι) : G.len i j = G.len j i := by unfold len; rw [G.wt_comm]

/-- Moving both endpoints to same-block nodes with larger factors does not lengthen an edge. -/
lemma len_le {a a' b b' : ι} (hb : G.blk a = G.blk a') (hv : G.v a ≤ G.v a')
    (hb2 : G.blk b = G.blk b') (hv2 : G.v b ≤ G.v b') : G.len a' b' ≤ G.len a b := by
  unfold len wt
  rw [← hb, ← hb2]
  have hk := G.κ_pos (G.blk a) (G.blk b)
  have := G.v_pos a; have := G.v_pos b; have := G.v_pos a'
  apply one_div_le_one_div_of_le (by positivity)
  exact mul_le_mul (mul_le_mul_of_nonneg_left hv hk.le) hv2 (G.v_pos b).le (by positivity)

lemma len_lt_right {a a' b b' : ι} (hb : G.blk a = G.blk a') (hv : G.v a ≤ G.v a')
    (hb2 : G.blk b = G.blk b') (hv2 : G.v b < G.v b') : G.len a' b' < G.len a b := by
  unfold len wt
  rw [← hb, ← hb2]
  have hk := G.κ_pos (G.blk a) (G.blk b)
  have := G.v_pos a; have := G.v_pos b; have := G.v_pos a'
  apply one_div_lt_one_div_of_lt (by positivity)
  calc G.κ (G.blk a) (G.blk b) * G.v a * G.v b ≤ G.κ (G.blk a) (G.blk b) * G.v a' * G.v b :=
        mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_left hv hk.le) (G.v_pos b).le
    _ < G.κ (G.blk a) (G.blk b) * G.v a' * G.v b' := mul_lt_mul_of_pos_left hv2 (by positivity)

lemma len_lt_left {a a' b : ι} (hb : G.blk a = G.blk a') (hv : G.v a < G.v a') :
    G.len a' b < G.len a b := by
  rw [G.len_comm a' b, G.len_comm a b]
  exact G.len_lt_right rfl le_rfl hb hv

/-- Replacing interior vertices by same-block vertices with larger factors never lengthens a
walk. -/
lemma walkLen_map (g : ι → ι) (hgb : ∀ z, G.blk (g z) = G.blk z) (hgv : ∀ z, G.v z ≤ G.v (g z))
    (y : ι) : ∀ (l : List ι) (a a' : ι), G.blk a = G.blk a' → G.v a ≤ G.v a' →
      G.walkLen a' (l.map g) y ≤ G.walkLen a l y
  | [], a, a', hb, hv => by
    simp only [List.map, walkLen]; exact G.len_le hb hv rfl le_rfl
  | m :: l, a, a', hb, hv => by
    simp only [List.map, walkLen]
    have h1 := G.len_le hb hv (hgb m).symm (hgv m)
    have h2 := walkLen_map g hgb hgv y l m (g m) (hgb m).symm (hgv m)
    linarith

/-- ... and strictly shortens it if some interior vertex strictly improves. -/
lemma walkLen_map_lt (g : ι → ι) (hgb : ∀ z, G.blk (g z) = G.blk z)
    (hgv : ∀ z, G.v z ≤ G.v (g z)) (y : ι) : ∀ (l : List ι) (a a' : ι), G.blk a = G.blk a' →
      G.v a ≤ G.v a' → (∃ z ∈ l, G.v z < G.v (g z)) → G.walkLen a' (l.map g) y < G.walkLen a l y
  | [], _, _, _, _, ⟨z, hz, _⟩ => by simp at hz
  | m :: l, a, a', hb, hv, ⟨z, hz, hzlt⟩ => by
    simp only [List.map, walkLen]
    rcases List.mem_cons.1 hz with rfl | hz'
    · have h1 := G.len_lt_right hb hv (hgb z).symm hzlt
      have h2 := G.walkLen_map g hgb hgv y l z (g z) (hgb z).symm (hgv z)
      linarith
    · have h1 := G.len_le hb hv (hgb m).symm (hgv m)
      have h2 := walkLen_map_lt g hgb hgv y l m (g m) (hgb m).symm (hgv m) ⟨z, hz', hzlt⟩
      linarith

variable [DecidableEq ι]

/-- **Betweenness.** If `w` is beaten within its own block by `T`, then every walk using `w` as
an interior vertex is strictly longer than some walk that does not (substitute `T` for `w`).
So `w` is an interior vertex of no shortest walk, and its betweenness is zero. -/
theorem not_on_shortest_walk {w T : ι} (hb : G.blk T = G.blk w) (hv : G.v w < G.v T)
    (x y : ι) (l : List ι) (hwl : w ∈ l) :
    ∃ l' : List ι, w ∉ l' ∧ G.walkLen x l' y < G.walkLen x l y := by
  let g : ι → ι := fun z => if z = w then T else z
  have hTw : T ≠ w := fun h => by rw [h] at hv; exact lt_irrefl _ hv
  have hgb : ∀ z, G.blk (g z) = G.blk z := fun z => by
    by_cases h : z = w
    · simp only [g, h, ite_true, hb]
    · simp only [g, h, ite_false]
  have hgv : ∀ z, G.v z ≤ G.v (g z) := fun z => by
    by_cases h : z = w
    · simp only [g, h, ite_true]; exact hv.le
    · simp only [g, h, ite_false, le_refl]
  refine ⟨l.map g, ?_, G.walkLen_map_lt g hgb hgv y l x x rfl le_rfl
    ⟨w, hwl, by simp only [g, ite_true]; exact hv⟩⟩
  intro hmem
  obtain ⟨z, _, hz⟩ := List.mem_map.1 hmem
  by_cases h : z = w
  · simp only [g, h, ite_true] at hz; exact hTw hz
  · simp only [g, h, ite_false] at hz

/-- Corollary: a shortest walk never passes through a node beaten within its block. -/
theorem not_mem_of_shortest {w T : ι} (hb : G.blk T = G.blk w) (hv : G.v w < G.v T)
    {x y : ι} {l : List ι} (hl : ∀ l', G.walkLen x l y ≤ G.walkLen x l' y) : w ∉ l := by
  intro hwl
  obtain ⟨l', -, hlt⟩ := G.not_on_shortest_walk hb hv x y l hwl
  linarith [hl l']

variable [Fintype ι] [DecidableEq β]

/-- Node strength: total edge weight. -/
noncomputable def strength (i : ι) : ℝ := ∑ j ∈ univ.erase i, G.wt i j

/-- **Strength.** Within a block, strength is strictly increasing in the node factor. -/
theorem strength_lt {i j : ι} (hij : i ≠ j) (hb : G.blk i = G.blk j) (hv : G.v i < G.v j)
    (h3 : ∃ m, m ≠ i ∧ m ≠ j) : G.strength i < G.strength j := by
  unfold strength
  have hj : j ∈ univ.erase i := mem_erase.2 ⟨hij.symm, mem_univ _⟩
  have hi : i ∈ univ.erase j := mem_erase.2 ⟨hij, mem_univ _⟩
  rw [← add_sum_erase _ _ hj, ← add_sum_erase _ _ hi,
    show (univ.erase j).erase i = (univ.erase i).erase j from Finset.erase_right_comm,
    G.wt_comm j i]
  have hne : ((univ.erase i).erase j).Nonempty := by
    obtain ⟨m, hmi, hmj⟩ := h3
    exact ⟨m, mem_erase.2 ⟨hmj, mem_erase.2 ⟨hmi, mem_univ _⟩⟩⟩
  have hlt : ∑ m ∈ (univ.erase i).erase j, G.wt i m < ∑ m ∈ (univ.erase i).erase j, G.wt j m := by
    refine sum_lt_sum_of_nonempty hne fun m _ => ?_
    unfold wt; rw [hb]
    have := G.κ_pos (G.blk j) (G.blk m); have := G.v_pos m
    exact mul_lt_mul_of_pos_right (mul_lt_mul_of_pos_left hv (by positivity)) (G.v_pos m)
  linarith

/-- Bridge strength: total edge weight to nodes in other blocks. -/
noncomputable def bridge (i : ι) : ℝ := ∑ j ∈ univ.filter (fun j => G.blk j ≠ G.blk i), G.wt i j

/-- **Bridge strength.** Within a block, bridge strength is strictly increasing in the node
factor (as long as another block is nonempty). -/
theorem bridge_lt {i j : ι} (hb : G.blk i = G.blk j) (hv : G.v i < G.v j)
    (hother : ∃ m, G.blk m ≠ G.blk i) : G.bridge i < G.bridge j := by
  unfold bridge
  rw [show (univ.filter fun m => G.blk m ≠ G.blk j) = univ.filter fun m => G.blk m ≠ G.blk i by
    rw [hb]]
  obtain ⟨m, hm⟩ := hother
  refine sum_lt_sum_of_nonempty ⟨m, mem_filter.2 ⟨mem_univ _, hm⟩⟩ fun k _ => ?_
  unfold wt; rw [hb]
  have := G.κ_pos (G.blk j) (G.blk k)
  exact mul_lt_mul_of_pos_right (mul_lt_mul_of_pos_left hv (by positivity)) (G.v_pos k)

/-! ### Shortest walks exist; closeness -/

lemma walkLen_ge (ε : ℝ) (hε : ∀ a b, ε ≤ G.len a b) :
    ∀ (x : ι) (l : List ι) (y : ι), ((l.length : ℝ) + 1) * ε ≤ G.walkLen x l y
  | x, [], y => by simp only [List.length_nil, Nat.cast_zero, zero_add, one_mul, walkLen]; exact hε x y
  | x, m :: l, y => by
    have h1 := walkLen_ge ε hε m l y
    have h2 := hε x m
    simp only [walkLen, List.length_cons, Nat.cast_add, Nat.cast_one]
    linarith

/-- Shortest walks exist. -/
theorem exists_shortest (x y : ι) : ∃ l : List ι, ∀ l', G.walkLen x l y ≤ G.walkLen x l' y := by
  obtain ⟨p, -, hp⟩ := Finset.exists_min_image (univ : Finset (ι × ι))
    (fun p => G.len p.1 p.2) ⟨(x, y), mem_univ _⟩
  have hε0 : 0 < G.len p.1 p.2 := G.len_pos _ _
  have hε : ∀ a b, G.len p.1 p.2 ≤ G.len a b := fun a b => hp (a, b) (mem_univ _)
  obtain ⟨n, hn⟩ := exists_nat_gt (G.len x y / G.len p.1 p.2)
  obtain ⟨l, hl, hmin⟩ := Set.exists_min_image {l : List ι | l.length ≤ n}
    (fun l => G.walkLen x l y) (List.finite_length_le ι n) ⟨[], by simp⟩
  refine ⟨l, fun l' => ?_⟩
  by_cases h : l'.length ≤ n
  · exact hmin l' h
  · have h1 := G.walkLen_ge _ hε x l' y
    have h2 := hmin [] (by simp)
    have h3 : G.len x y < (n : ℝ) * G.len p.1 p.2 := by rwa [div_lt_iff₀ hε0] at hn
    have h4 : (n : ℝ) ≤ l'.length := by exact_mod_cast (not_le.mp h).le
    simp only [walkLen] at h2
    nlinarith

/-- Shortest-walk distance. -/
noncomputable def dist (x y : ι) : ℝ :=
  G.walkLen x (Classical.choose (G.exists_shortest x y)) y

lemma dist_le (x y : ι) (l : List ι) : G.dist x y ≤ G.walkLen x l y :=
  Classical.choose_spec (G.exists_shortest x y) l

lemma walkLen_append (x m y : ι) : ∀ l : List ι,
    G.walkLen x (l ++ [m]) y = G.walkLen x l m + G.len m y := by
  intro l
  induction l generalizing x with
  | nil => simp [walkLen]
  | cons a l ih => simp only [List.cons_append, walkLen, ih]; ring

lemma walkLen_reverse : ∀ (l : List ι) (x y : ι), G.walkLen x l y = G.walkLen y l.reverse x
  | [], x, y => by simp [walkLen, G.len_comm]
  | m :: l, x, y => by
    rw [List.reverse_cons, G.walkLen_append, ← walkLen_reverse l m y]
    simp only [walkLen]; rw [G.len_comm x m]; ring

lemma dist_comm (x y : ι) : G.dist x y = G.dist y x := by
  apply le_antisymm
  · calc G.dist x y ≤ G.walkLen x (Classical.choose (G.exists_shortest y x)).reverse y :=
          G.dist_le x y _
      _ = G.walkLen y (Classical.choose (G.exists_shortest y x)) x := by
          rw [G.walkLen_reverse _ x y, List.reverse_reverse]
      _ = G.dist y x := rfl
  · calc G.dist y x ≤ G.walkLen y (Classical.choose (G.exists_shortest x y)).reverse x :=
          G.dist_le y x _
      _ = G.walkLen x (Classical.choose (G.exists_shortest x y)) y := by
          rw [G.walkLen_reverse _ y x, List.reverse_reverse]
      _ = G.dist x y := rfl

lemma walkLen_start_lt {a a' : ι} (hb : G.blk a = G.blk a') (hv : G.v a < G.v a') (y : ι) :
    ∀ l : List ι, G.walkLen a' l y < G.walkLen a l y
  | [] => by simp only [walkLen]; exact G.len_lt_left hb hv
  | m :: l => by simp only [walkLen]; linarith [G.len_lt_left (b := m) hb hv]

/-- Farness: total shortest-walk distance to all other nodes (closeness is its reciprocal). -/
noncomputable def farness (i : ι) : ℝ := ∑ m ∈ univ.erase i, G.dist i m

/-- **Closeness.** Within a block, a node with a larger factor is strictly closer in total. -/
theorem farness_lt {i j : ι} (hij : i ≠ j) (hb : G.blk i = G.blk j) (hv : G.v i < G.v j)
    (h3 : ∃ m, m ≠ i ∧ m ≠ j) : G.farness j < G.farness i := by
  unfold farness
  have hj : j ∈ univ.erase i := mem_erase.2 ⟨hij.symm, mem_univ _⟩
  have hi : i ∈ univ.erase j := mem_erase.2 ⟨hij, mem_univ _⟩
  rw [← add_sum_erase _ _ hj, ← add_sum_erase _ _ hi,
    show (univ.erase j).erase i = (univ.erase i).erase j from Finset.erase_right_comm,
    G.dist_comm j i]
  have hne : ((univ.erase i).erase j).Nonempty := by
    obtain ⟨m, hmi, hmj⟩ := h3
    exact ⟨m, mem_erase.2 ⟨hmj, mem_erase.2 ⟨hmi, mem_univ _⟩⟩⟩
  have hlt : ∑ m ∈ (univ.erase i).erase j, G.dist j m
      < ∑ m ∈ (univ.erase i).erase j, G.dist i m := by
    refine sum_lt_sum_of_nonempty hne fun m _ => ?_
    calc G.dist j m ≤ G.walkLen j (Classical.choose (G.exists_shortest i m)) m := G.dist_le _ _ _
      _ < G.walkLen i (Classical.choose (G.exists_shortest i m)) m := G.walkLen_start_lt hb hv m _
      _ = G.dist i m := rfl
  linarith

end BlockNet

/-! ## Part 2: factor models with simple structure -/

/-- A factor model with simple structure: item `i` loads only on factor `blk i`, with loading
`lam i > 0` and unique variance `theta i > 0`. The factors have a positive-definite covariance
matrix `Phi`, which can be arbitrary, so the factors may be correlated. -/
structure SSModel (ι β : Type*) [Fintype β] [DecidableEq β] where
  blk : ι → β
  lam : ι → ℝ
  theta : ι → ℝ
  Phi : Matrix β β ℝ
  lam_pos : ∀ i, 0 < lam i
  theta_pos : ∀ i, 0 < theta i
  Phi_pd : Phi.PosDef

namespace SSModel

variable {ι β : Type*} [Fintype ι] [DecidableEq ι] [Fintype β] [DecidableEq β] (F : SSModel ι β)

/-- Signal-to-noise ratio `λᵢ² / θᵢ`. -/
noncomputable def t (i : ι) : ℝ := F.lam i ^ 2 / F.theta i

/-- Communality (squared standardized loading when factor variances are 1). -/
noncomputable def h2 (i : ι) : ℝ := F.lam i ^ 2 / (F.lam i ^ 2 + F.theta i)

noncomputable def a (i : ι) : ℝ := F.lam i / F.theta i

/-- `Sb b = ∑_{i ∈ factor b} λᵢ²/θᵢ`, the diagonal of `D = Λᵀ Θ⁻¹ Λ`. -/
noncomputable def Sb (b : β) : ℝ := ∑ i ∈ univ.filter (fun i => F.blk i = b), F.t i

noncomputable def D : Matrix β β ℝ := Matrix.diagonal F.Sb

/-- `N = (Φ⁻¹ + D)⁻¹`, the block coupling of the network. -/
noncomputable def N : Matrix β β ℝ := (F.Phi⁻¹ + F.D)⁻¹

/-- Loading matrix with simple structure. -/
def Lam : Matrix ι β ℝ := Matrix.of fun i b => if F.blk i = b then F.lam i else 0

/-- Model-implied covariance matrix `Σ = ΛΦΛᵀ + Θ`, written out entrywise. -/
noncomputable def Sigma : Matrix ι ι ℝ :=
  Matrix.of fun i j => (if i = j then F.theta i else 0) + F.lam i * F.lam j * F.Phi (F.blk i) (F.blk j)

/-- Precision matrix by Woodbury: `Θ⁻¹ - Θ⁻¹ Λ N Λᵀ Θ⁻¹`, written out entrywise. -/
noncomputable def K : Matrix ι ι ℝ :=
  Matrix.of fun i j => (if i = j then 1 / F.theta i else 0) - F.a i * F.a j * F.N (F.blk i) (F.blk j)

/-- Partial correlation of items `i`, `j` given all others. -/
noncomputable def pcor (i j : ι) : ℝ :=
  -(F.Sigma⁻¹ i j) / Real.sqrt (F.Sigma⁻¹ i i * F.Sigma⁻¹ j j)

lemma t_pos (i : ι) : 0 < F.t i := by
  unfold t; have := F.lam_pos i; have := F.theta_pos i; positivity

lemma Sb_nonneg (b : β) : 0 ≤ F.Sb b := sum_nonneg fun i _ => (F.t_pos i).le

lemma D_psd : F.D.PosSemidef := by
  unfold D
  rw [Matrix.posSemidef_diagonal_iff]
  exact F.Sb_nonneg

lemma inner_pd : (F.Phi⁻¹ + F.D).PosDef := F.Phi_pd.inv.add_posSemidef F.D_psd

lemma N_pd : F.N.PosDef := F.inner_pd.inv

lemma N_symm (b c : β) : F.N b c = F.N c b := by
  have := F.N_pd.isHermitian.apply c b
  simpa using this

lemma N_eq : (F.Phi * F.D + 1) * F.N = F.Phi := by
  have h1 : F.Phi * F.Phi⁻¹ = 1 :=
    Matrix.mul_nonsing_inv _ (isUnit_iff_ne_zero.2 F.Phi_pd.det_pos.ne')
  have h2 : (F.Phi⁻¹ + F.D) * F.N = 1 :=
    Matrix.mul_nonsing_inv _ (isUnit_iff_ne_zero.2 F.inner_pd.det_pos.ne')
  calc (F.Phi * F.D + 1) * F.N = F.Phi * F.Phi⁻¹ * F.N + F.Phi * F.D * F.N := by
        rw [h1, Matrix.add_mul, Matrix.one_mul]; abel
    _ = F.Phi * ((F.Phi⁻¹ + F.D) * F.N) := by
        simp only [Matrix.add_mul, Matrix.mul_add, Matrix.mul_assoc]
    _ = F.Phi := by rw [h2, Matrix.mul_one]

/-- Entry form of `(Φ D + 1) N = Φ`. -/
lemma N_eq_apply (x y : β) :
    ∑ b, F.Phi x b * F.Sb b * F.N b y + F.N x y = F.Phi x y := by
  have := congrFun (congrFun F.N_eq x) y
  rw [Matrix.add_mul, Matrix.one_mul, Matrix.add_apply, Matrix.mul_apply] at this
  simpa [D, Matrix.mul_diagonal] using this

lemma Sigma_eq : F.Sigma = F.Lam * F.Phi * F.Lamᴴ + Matrix.diagonal F.theta := by
  ext i j
  simp only [Sigma, Lam, Matrix.of_apply, Matrix.add_apply, Matrix.diagonal_apply,
    Matrix.mul_apply, Matrix.conjTranspose_apply, star_trivial, ite_mul, zero_mul, mul_ite,
    mul_zero, sum_ite_eq, mem_univ, ite_true]
  ring

lemma Sigma_pd : F.Sigma.PosDef := by
  rw [F.Sigma_eq, add_comm]
  exact (Matrix.posDef_diagonal_iff.2 F.theta_pos).add_posSemidef
    (F.Phi_pd.posSemidef.mul_mul_conjTranspose_same F.Lam)

lemma Sigma_mul_K : F.Sigma * F.K = 1 := by
  have hθ := F.theta_pos
  have hta : ∀ j, F.lam j * F.a j = F.t j := fun j => by
    unfold a t; have := hθ j; field_simp
  have hfib : ∀ x y : β, ∑ j, F.t j * F.Phi x (F.blk j) * F.N (F.blk j) y
      = ∑ b, F.Phi x b * F.Sb b * F.N b y := by
    intro x y
    rw [← Finset.sum_fiberwise univ F.blk]
    refine sum_congr rfl fun b _ => ?_
    have : ∑ j ∈ univ.filter (fun j => F.blk j = b), F.t j * F.Phi x (F.blk j) * F.N (F.blk j) y
        = ∑ j ∈ univ.filter (fun j => F.blk j = b), F.t j * F.Phi x b * F.N b y :=
      sum_congr rfl fun j hj => by rw [(mem_filter.1 hj).2]
    rw [this, ← sum_mul, ← sum_mul]
    unfold Sb; ring
  ext i k
  rw [Matrix.mul_apply, Matrix.one_apply]
  simp only [Sigma, K, Matrix.of_apply]
  have expand : ∀ j, ((if i = j then F.theta i else 0) +
        F.lam i * F.lam j * F.Phi (F.blk i) (F.blk j)) *
      ((if j = k then 1 / F.theta j else 0) - F.a j * F.a k * F.N (F.blk j) (F.blk k))
      = (if i = j then F.theta i * ((if j = k then 1 / F.theta j else 0)
            - F.a j * F.a k * F.N (F.blk j) (F.blk k)) else 0)
        + (if j = k then F.lam i * F.lam j * F.Phi (F.blk i) (F.blk j) / F.theta j else 0)
        - F.lam i * F.a k * ((F.lam j * F.a j) * F.Phi (F.blk i) (F.blk j) * F.N (F.blk j) (F.blk k)) := by
    intro j; split_ifs <;> ring
  rw [sum_congr rfl fun j _ => expand j, sum_sub_distrib, sum_add_distrib,
    sum_ite_eq, sum_ite_eq', ← mul_sum]
  simp only [mem_univ, ite_true, hta]
  rw [hfib, (eq_sub_of_add_eq (F.N_eq_apply (F.blk i) (F.blk k)))]
  have hθi := hθ i
  have hak : F.lam i * F.lam k * F.Phi (F.blk i) (F.blk k) / F.theta k
      = F.lam i * F.a k * F.Phi (F.blk i) (F.blk k) := by unfold a; ring
  have hta' : F.theta i * F.a i = F.lam i := by unfold a; field_simp
  have hinv : F.theta i * (1 / F.theta i) = 1 := by field_simp
  rw [hak]
  split_ifs with hik
  · subst hik
    linear_combination hinv + (-(F.N (F.blk i) (F.blk i) * F.a i)) * hta'
  · linear_combination (-(F.N (F.blk i) (F.blk k) * F.a k)) * hta'

lemma Sigma_inv : F.Sigma⁻¹ = F.K := Matrix.inv_eq_right_inv F.Sigma_mul_K

lemma K_diag_pos (i : ι) : 0 < F.K i i := by
  rw [← F.Sigma_inv]; exact F.Sigma_pd.inv.diag_pos

lemma K_diag (i : ι) : F.K i i = (1 - F.N (F.blk i) (F.blk i) * F.t i) / F.theta i := by
  have hθ := F.theta_pos i
  simp only [K, Matrix.of_apply, ite_true, a, t]
  field_simp

lemma gap_pos (i : ι) : 0 < 1 - F.N (F.blk i) (F.blk i) * F.t i := by
  have h := F.K_diag_pos i
  rw [F.K_diag] at h
  exact (div_pos_iff_of_pos_right (F.theta_pos i)).1 h

/-- Node factor of item `i`. -/
noncomputable def w (i : ι) : ℝ := F.a i / Real.sqrt (F.K i i)

lemma w_pos (i : ι) : 0 < F.w i := by
  unfold w a
  have := F.lam_pos i; have := F.theta_pos i; have := Real.sqrt_pos.2 (F.K_diag_pos i)
  positivity

/-- **Block-product form.** `ρᵢⱼ = N (blk i) (blk j) · wᵢ · wⱼ`. -/
theorem pcor_eq {i j : ι} (hij : i ≠ j) :
    F.pcor i j = F.N (F.blk i) (F.blk j) * F.w i * F.w j := by
  have hi := F.K_diag_pos i; have hj := F.K_diag_pos j
  unfold pcor w
  rw [F.Sigma_inv, Real.sqrt_mul hi.le]
  simp only [K, Matrix.of_apply, hij, ite_false]
  have := Real.sqrt_pos.2 hi; have := Real.sqrt_pos.2 hj
  field_simp
  ring

lemma w_sq (i : ι) : F.w i ^ 2 = F.t i / (1 - F.N (F.blk i) (F.blk i) * F.t i) := by
  have hK := F.K_diag_pos i
  have hθ := F.theta_pos i
  have hg := F.gap_pos i
  unfold w
  rw [div_pow, Real.sq_sqrt hK.le, F.K_diag]
  unfold a t
  field_simp

/-- **Within a factor, the node factor ranks items exactly by `λ²/θ`.** -/
theorem w_lt_iff {i j : ι} (hb : F.blk i = F.blk j) : F.w i < F.w j ↔ F.t i < F.t j := by
  have hgi := F.gap_pos i; have hgj := F.gap_pos j
  have hti := F.t_pos i; have htj := F.t_pos j
  rw [← sq_lt_sq₀ (F.w_pos i).le (F.w_pos j).le, F.w_sq, F.w_sq, hb]
  rw [hb] at hgi
  rw [div_lt_div_iff₀ hgi hgj]
  constructor <;> intro h <;> nlinarith

lemma t_lt_iff {i j : ι} : F.t i < F.t j ↔ F.h2 i < F.h2 j := by
  have hθi := F.theta_pos i; have hθj := F.theta_pos j
  have hli := F.lam_pos i; have hlj := F.lam_pos j
  unfold t h2
  rw [div_lt_div_iff₀ hθi hθj, div_lt_div_iff₀ (by positivity) (by positivity)]
  constructor <;> intro h <;> nlinarith

/-! ### The model's network as a block-product network -/

variable (hN0 : ∀ b c, F.N b c ≠ 0)

/-- The partial-correlation network of `F`, as a block-product network with coupling `|N|`
(assuming every entry of `N` is nonzero, the generic case). -/
noncomputable def net : BlockNet ι β where
  blk := F.blk
  κ := fun b c => |F.N b c|
  v := F.w
  κ_pos := fun b c => abs_pos.2 (hN0 b c)
  κ_symm := fun b c => by simp only [F.N_symm b c]
  v_pos := F.w_pos

lemma net_wt {i j : ι} (hij : i ≠ j) : |F.pcor i j| = (F.net hN0).wt i j := by
  rw [F.pcor_eq hij, BlockNet.wt]
  simp only [net, abs_mul, abs_of_pos (F.w_pos i), abs_of_pos (F.w_pos j)]

/-- Edge lengths `1/|ρ|` of the model's network are the block-product network's lengths. -/
lemma net_len {i j : ι} (hij : i ≠ j) : 1 / |F.pcor i j| = (F.net hN0).len i j := by
  rw [F.net_wt hN0 hij]; rfl

/-- Strength of item `i` in the partial-correlation network. -/
noncomputable def pstrength (i : ι) : ℝ := ∑ j ∈ univ.erase i, |F.pcor i j|

/-- Bridge strength: summed |partial correlation| with items of other factors. -/
noncomputable def pbridge (i : ι) : ℝ :=
  ∑ j ∈ univ.filter (fun j => F.blk j ≠ F.blk i), |F.pcor i j|

/-- **Theorem (strength).** Within a factor, strength ranks items by communality. -/
theorem model_strength_lt (hN0 : ∀ b c, F.N b c ≠ 0) {i j : ι} (hij : i ≠ j) (hb : F.blk i = F.blk j)
    (h3 : ∃ m, m ≠ i ∧ m ≠ j) (h : F.h2 i < F.h2 j) : F.pstrength i < F.pstrength j := by
  have e : ∀ k, F.pstrength k = (F.net hN0).strength k := fun k => by
    unfold pstrength BlockNet.strength
    exact sum_congr rfl fun m hm => F.net_wt hN0 (Ne.symm (ne_of_mem_erase hm))
  rw [e, e]
  exact (F.net hN0).strength_lt hij hb ((F.w_lt_iff hb).2 (F.t_lt_iff.2 h)) h3

/-- **Theorem (bridge strength).** Within a factor, bridge strength ranks items by
communality, even though no item cross-loads: "bridge symptoms" are simply the best
indicators of their own factor. -/
theorem model_bridge_lt (hN0 : ∀ b c, F.N b c ≠ 0) {i j : ι} (hb : F.blk i = F.blk j) (hother : ∃ m, F.blk m ≠ F.blk i)
    (h : F.h2 i < F.h2 j) : F.pbridge i < F.pbridge j := by
  have e : ∀ k, F.pbridge k = (F.net hN0).bridge k := fun k => by
    unfold pbridge BlockNet.bridge
    refine sum_congr rfl fun m hm => F.net_wt hN0 ?_
    intro hkm; subst hkm; exact (mem_filter.1 hm).2 rfl
  rw [e, e]
  exact (F.net hN0).bridge_lt hb ((F.w_lt_iff hb).2 (F.t_lt_iff.2 h)) hother

/-- **Theorem (betweenness).** An item that is not a best item of its own factor lies on no
shortest path: substituting a better item of the same factor strictly shortens any walk
through it. So only each factor's top item can have nonzero betweenness. -/
theorem model_betweenness {v T : ι} (hb : F.blk T = F.blk v) (h : F.h2 v < F.h2 T)
    (x y : ι) (l : List ι) (hvl : v ∈ l) :
    ∃ l' : List ι, v ∉ l' ∧ (F.net hN0).walkLen x l' y < (F.net hN0).walkLen x l y :=
  (F.net hN0).not_on_shortest_walk hb ((F.w_lt_iff hb.symm).2 (F.t_lt_iff.2 h)) x y l hvl

/-- **Theorem (closeness).** Within a factor, the item with higher communality is strictly
closer (in total shortest-path distance) to all other items. -/
theorem model_farness_lt {i j : ι} (hij : i ≠ j) (hb : F.blk i = F.blk j)
    (h3 : ∃ m, m ≠ i ∧ m ≠ j) (h : F.h2 i < F.h2 j) :
    (F.net hN0).farness j < (F.net hN0).farness i :=
  (F.net hN0).farness_lt hij hb ((F.w_lt_iff hb).2 (F.t_lt_iff.2 h)) h3

end SSModel

end FactorNetworks

#print axioms FactorNetworks.SSModel.pcor_eq
#print axioms FactorNetworks.SSModel.model_strength_lt
#print axioms FactorNetworks.SSModel.model_bridge_lt
#print axioms FactorNetworks.SSModel.model_betweenness
#print axioms FactorNetworks.SSModel.model_farness_lt
#print axioms FactorNetworks.BlockNet.not_mem_of_shortest
