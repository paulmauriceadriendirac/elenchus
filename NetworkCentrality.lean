import Mathlib

/-!
# Centrality in the partial-correlation network of a one-factor model

Network psychometrics estimates the partial-correlation network (Gaussian graphical model)
of a set of test items and reports node centralities: strength, closeness and betweenness.
Simulation studies (Hallquist, Wright & Molenaar 2021; Christensen & Golino 2021) found that
under a one-factor model strength correlates ≈ .98, closeness ≈ .94 and betweenness ≈ .74
with factor loadings. This file proves what happens exactly, in the population.

Model: `X = λ F + ε`, `Var F = 1`, loadings `λᵢ > 0`, unique variances `θᵢ > 0`.
Write `tᵢ = λᵢ² / θᵢ` (an increasing function of the communality `hᵢ² = λᵢ²/(λᵢ² + θᵢ)`),
`S = ∑ tₖ`, and `uᵢ = √(tᵢ / (1 + S - tᵢ))`.

1. `pcor_eq`: the partial correlation of items `i ≠ j` given all others is `uᵢ uⱼ`.
   (The product form is known: Salgueiro, Smith & McDonald, Psychometrika 2008, in a
   different parametrization. The closed form in `λ, θ` is included for completeness.)
2. `strength_lt`: with at least 3 items, node strength is strictly increasing in the
   communality, so strength ranks items exactly as the loadings do.
3. `farness_lt`: with distances `1/|pcor|` (the usual convention), every shortest path is
   either the direct edge or a two-step path through the top-loading item, and closeness
   ranks items exactly as the loadings do.
4. `not_on_shortest_path`: any item that is not a top-loading item lies on no shortest path
   as an interior vertex. So its betweenness is zero.
5. `via_top_le_iff`: the top item `M` is on a shortest `x`–`y` path iff `uₓ + u_y ≤ u_M`. With
   equal loadings, every betweenness is zero.

Parts 2–5 are stated for any network with product edge weights `uᵢ uⱼ`, then specialized.
-/

open Finset

set_option linter.unusedSectionVars false

namespace OneFactorNetwork

/-! ## Part A: networks with product edge weights -/

section Product

variable {ι : Type*} [Fintype ι] [DecidableEq ι] (u : ι → ℝ)

/-- Edge length `1 / (uₓ u_y)`, i.e. the reciprocal of the edge weight. -/
noncomputable def len (x y : ι) : ℝ := 1 / (u x * u y)

/-- Length of the walk `x → l₁ → ⋯ → lₖ → y`; `l` lists the interior vertices. -/
noncomputable def walkLen : ι → List ι → ι → ℝ
  | x, [], y => len u x y
  | x, m :: l, y => len u x m + walkLen m l y

variable {u}

lemma len_pos (hu : ∀ i, 0 < u i) (x y : ι) : 0 < len u x y := by
  unfold len; have := hu x; have := hu y; positivity

lemma len_comm (x y : ι) : len u x y = len u y x := by unfold len; rw [mul_comm]

/-- Edges at a node with larger weight factor are shorter. -/
lemma len_le_of_le (hu : ∀ i, 0 < u i) {x x' : ι} (h : u x ≤ u x') (y : ι) :
    len u x' y ≤ len u x y := by
  unfold len
  have := hu x; have := hu x'; have := hu y
  apply one_div_le_one_div_of_le (by positivity)
  exact mul_le_mul_of_nonneg_right h (le_of_lt (hu y))

lemma len_lt_of_lt (hu : ∀ i, 0 < u i) {x x' : ι} (h : u x < u x') (y : ι) :
    len u x' y < len u x y := by
  unfold len
  have := hu x; have := hu x'; have := hu y
  apply one_div_lt_one_div_of_lt (by positivity)
  exact mul_lt_mul_of_pos_right h (hu y)

variable {M : ι}

/-- Every walk ends with an edge at least as long as the edge from the top node. -/
lemma len_top_le_walkLen (hu : ∀ i, 0 < u i) (hM : ∀ i, u i ≤ u M) (y : ι) :
    ∀ (a : ι) (l : List ι), len u M y ≤ walkLen u a l y
  | a, [] => len_le_of_le hu (hM a) y
  | a, m :: l => by
    have h1 := len_top_le_walkLen hu hM y m l
    have h2 := len_pos hu a m
    simp only [walkLen]
    linarith

/-- Every walk with at least one interior vertex is at least as long as the path via `M`. -/
lemma via_top_le_walkLen (hu : ∀ i, 0 < u i) (hM : ∀ i, u i ≤ u M) (x y : ι) :
    ∀ (m : ι) (l : List ι), len u x M + len u M y ≤ walkLen u x (m :: l) y := by
  intro m l
  have h1 : len u x M ≤ len u x m := by
    rw [len_comm x M, len_comm x m]; exact len_le_of_le hu (hM m) x
  have h2 := len_top_le_walkLen hu hM y m l
  simp only [walkLen]
  linarith

/-- A walk through a non-top vertex is strictly longer than the path via `M`. -/
lemma via_top_lt_walkLen (hu : ∀ i, 0 < u i) (hM : ∀ i, u i ≤ u M) (x y v : ι)
    (hv : u v < u M) (l : List ι) (hvl : v ∈ l) : len u x M + len u M y < walkLen u x l y := by
  match l, hvl with
  | [m], hvl =>
    have hm : m = v := by simpa [eq_comm] using hvl
    subst hm
    have h1 : len u x M < len u x m := by
      rw [len_comm x M, len_comm x m]; exact len_lt_of_lt hu hv x
    have h2 : len u M y < len u m y := len_lt_of_lt hu hv y
    simp only [walkLen]
    linarith
  | m :: m' :: l, _ =>
    have h1 : len u x M ≤ len u x m := by
      rw [len_comm x M, len_comm x m]; exact len_le_of_le hu (hM m) x
    have h2 := len_top_le_walkLen hu hM y m' l
    have h3 := len_pos hu m m'
    simp only [walkLen]
    linarith

/-- Shortest-path distance (proved below to be the minimum over all walks). -/
noncomputable def dist (u : ι → ℝ) (M x y : ι) : ℝ := min (len u x y) (len u x M + len u M y)

/-- `dist` is exactly the shortest-path distance: it is attained, and no walk is shorter. -/
theorem dist_is_shortest (hu : ∀ i, 0 < u i) (hM : ∀ i, u i ≤ u M) (x y : ι) :
    (∀ l : List ι, dist u M x y ≤ walkLen u x l y) ∧
      ∃ l : List ι, walkLen u x l y = dist u M x y := by
  refine ⟨fun l => ?_, ?_⟩
  · rcases l with _ | ⟨m, l⟩
    · exact min_le_left _ _
    · exact (min_le_right _ _).trans (via_top_le_walkLen hu hM x y m l)
  · rcases le_total (len u x y) (len u x M + len u M y) with h | h
    · exact ⟨[], by simp [walkLen, dist, min_eq_left h]⟩
    · exact ⟨[M], by simp [walkLen, dist, min_eq_right h]⟩

lemma dist_comm (M x y : ι) : dist u M x y = dist u M y x := by
  unfold dist; rw [len_comm x y, len_comm x M, len_comm M y, add_comm]

/-- **Betweenness.** A vertex that is not a top vertex is never an interior vertex of a
shortest path: any walk through it is beaten by a simple path avoiding it (the direct edge if
an endpoint is `M`, otherwise the path via `M`). -/
theorem not_on_shortest_path (hu : ∀ i, 0 < u i) (hM : ∀ i, u i ≤ u M) (x y v : ι)
    (hv : u v < u M) (l : List ι) (hvl : v ∈ l) :
    ∃ l' : List ι, v ∉ l' ∧ (∀ z ∈ l', z ≠ x ∧ z ≠ y) ∧ walkLen u x l' y < walkLen u x l y := by
  have hvia := via_top_lt_walkLen hu hM x y v hv l hvl
  have hvM : v ≠ M := fun h => by rw [h] at hv; exact lt_irrefl _ hv
  by_cases hxy : x = M ∨ y = M
  · refine ⟨[], by simp, by simp, ?_⟩
    simp only [walkLen]
    rcases hxy with rfl | rfl
    · have := len_pos hu x x; linarith
    · have := len_pos hu y y; linarith
  · rw [not_or] at hxy
    refine ⟨[M], by simpa [eq_comm] using hvM.symm, ?_, ?_⟩
    · intro z hz
      simp only [List.mem_singleton] at hz
      subst hz
      exact ⟨fun h => hxy.1 h.symm, fun h => hxy.2 h.symm⟩
    · simpa [walkLen] using hvia

/-- The top vertex lies on a shortest `x`–`y` path iff `uₓ + u_y ≤ u_M`. -/
theorem via_top_le_iff (hu : ∀ i, 0 < u i) (x y : ι) :
    len u x M + len u M y ≤ len u x y ↔ u x + u y ≤ u M := by
  have hx := hu x; have hy := hu y; have hM := hu M
  unfold len
  rw [div_add_div _ _ (by positivity) (by positivity), div_le_div_iff₀ (by positivity) (by positivity)]
  constructor
  · intro h
    have : (u x * u y) * ((u x + u y) * u M) ≤ (u x * u y) * (u M * u M) := by nlinarith
    have h2 := le_of_mul_le_mul_left this (by positivity)
    nlinarith
  · intro h
    have : (1 * (u M * u y) + u x * u M * 1) * (u x * u y) ≤ u x * u M * (u M * u y) := by
      have : u M * (u x * u y) * (u x + u y) ≤ u M * (u x * u y) * u M :=
        mul_le_mul_of_nonneg_left h (by positivity)
      nlinarith
    linarith

/-- Strength: the sum of a node's edge weights. -/
noncomputable def strength (u : ι → ℝ) (i : ι) : ℝ := ∑ j ∈ univ.erase i, u i * u j

/-- **Strength.** In a product network with at least three nodes, strength is strictly
increasing in the node factor. -/
theorem strength_lt_of_lt (hu : ∀ i, 0 < u i) {i j : ι} (hij : i ≠ j) (h : u i < u j)
    (h3 : ∃ m, m ≠ i ∧ m ≠ j) : strength u i < strength u j := by
  unfold strength
  have hj : j ∈ univ.erase i := mem_erase.2 ⟨hij.symm, mem_univ _⟩
  have hi : i ∈ univ.erase j := mem_erase.2 ⟨hij, mem_univ _⟩
  rw [← add_sum_erase _ _ hj, ← add_sum_erase _ _ hi,
    show (univ.erase j).erase i = (univ.erase i).erase j from Finset.erase_right_comm]
  have hne : ((univ.erase i).erase j).Nonempty := by
    obtain ⟨m, hmi, hmj⟩ := h3
    exact ⟨m, mem_erase.2 ⟨hmj, mem_erase.2 ⟨hmi, mem_univ _⟩⟩⟩
  have hlt : ∑ x ∈ (univ.erase i).erase j, u i * u x < ∑ x ∈ (univ.erase i).erase j, u j * u x :=
    sum_lt_sum_of_nonempty hne fun m _ => mul_lt_mul_of_pos_right h (hu m)
  rw [mul_comm (u i) (u j)]
  linarith

/-- Farness: total shortest-path distance to all other nodes (closeness is its reciprocal). -/
noncomputable def farness (u : ι → ℝ) (M i : ι) : ℝ := ∑ j ∈ univ.erase i, dist u M i j

/-- **Closeness.** With at least three nodes, a node with a larger factor is strictly closer to
everyone else in total, so closeness is strictly increasing in the node factor. -/
theorem farness_lt_of_lt (hu : ∀ i, 0 < u i) {i j : ι} (hij : i ≠ j) (h : u i < u j)
    (h3 : ∃ m, m ≠ i ∧ m ≠ j) : farness u M j < farness u M i := by
  unfold farness
  have hj : j ∈ univ.erase i := mem_erase.2 ⟨hij.symm, mem_univ _⟩
  have hi : i ∈ univ.erase j := mem_erase.2 ⟨hij, mem_univ _⟩
  rw [← add_sum_erase _ _ hj, ← add_sum_erase _ _ hi,
    show (univ.erase j).erase i = (univ.erase i).erase j from Finset.erase_right_comm,
    dist_comm M j i]
  have hne : ((univ.erase i).erase j).Nonempty := by
    obtain ⟨m, hmi, hmj⟩ := h3
    exact ⟨m, mem_erase.2 ⟨hmj, mem_erase.2 ⟨hmi, mem_univ _⟩⟩⟩
  have hlt : ∑ m ∈ (univ.erase i).erase j, dist u M j m
      < ∑ m ∈ (univ.erase i).erase j, dist u M i m := by
    refine sum_lt_sum_of_nonempty hne fun m _ => ?_
    unfold dist
    have e1 : len u j m < len u i m := len_lt_of_lt hu h m
    have e2 : len u j M < len u i M := len_lt_of_lt hu h M
    exact min_lt_min e1 (by linarith)
  linarith

end Product

/-! ## Part B: the one-factor model -/

/-- A one-factor model `X = λ F + ε` with `Var F = 1`, loadings `lam i > 0`, and unique
variances `theta i > 0`. -/
structure Model (ι : Type*) where
  lam : ι → ℝ
  theta : ι → ℝ
  lam_pos : ∀ i, 0 < lam i
  theta_pos : ∀ i, 0 < theta i

namespace Model

variable {ι : Type*} [Fintype ι] [DecidableEq ι] (F : Model ι)

/-- Signal-to-noise ratio `tᵢ = λᵢ² / θᵢ`. -/
noncomputable def t (i : ι) : ℝ := F.lam i ^ 2 / F.theta i

/-- Communality `hᵢ² = λᵢ² / (λᵢ² + θᵢ)`, the squared standardized loading. -/
noncomputable def h2 (i : ι) : ℝ := F.lam i ^ 2 / (F.lam i ^ 2 + F.theta i)

noncomputable def S : ℝ := ∑ k, F.t k
noncomputable def a (i : ι) : ℝ := F.lam i / F.theta i
noncomputable def c : ℝ := 1 / (1 + F.S)

/-- Model-implied covariance matrix `Σ = Θ + λλᵀ`. -/
noncomputable def Sigma : Matrix ι ι ℝ :=
  Matrix.of fun i j => (if i = j then F.theta i else 0) + F.lam i * F.lam j

/-- Precision matrix, by Sherman–Morrison: `Θ⁻¹ - c (Θ⁻¹λ)(Θ⁻¹λ)ᵀ`. -/
noncomputable def K : Matrix ι ι ℝ :=
  Matrix.of fun i j => (if i = j then 1 / F.theta i else 0) - F.c * F.a i * F.a j

/-- Partial correlation of items `i`, `j` given all others. -/
noncomputable def pcor (i j : ι) : ℝ :=
  -(F.Sigma⁻¹ i j) / Real.sqrt (F.Sigma⁻¹ i i * F.Sigma⁻¹ j j)

/-- The node factor of item `i`. -/
noncomputable def u (i : ι) : ℝ := Real.sqrt (F.t i / (1 + F.S - F.t i))

lemma t_pos (i : ι) : 0 < F.t i := by
  unfold t; have := F.lam_pos i; have := F.theta_pos i; positivity

lemma S_nonneg : 0 ≤ F.S := sum_nonneg fun k _ => (F.t_pos k).le

lemma t_le_S (i : ι) : F.t i ≤ F.S :=
  single_le_sum (f := F.t) (fun k _ => (F.t_pos k).le) (mem_univ i)

lemma gap_pos (i : ι) : 0 < 1 + F.S - F.t i := by have := F.t_le_S i; linarith

lemma u_pos (i : ι) : 0 < F.u i := by
  unfold u; have := F.t_pos i; have := F.gap_pos i
  exact Real.sqrt_pos.2 (by positivity)

lemma Sigma_mul_K : F.Sigma * F.K = 1 := by
  have hθ := F.theta_pos
  have hc : F.c * (1 + F.S) = 1 := by
    unfold c; have := F.S_nonneg; field_simp
  have hS : ∑ j, F.lam j * F.a j = F.S := by
    unfold S; refine sum_congr rfl fun j _ => ?_
    unfold a t; have := hθ j; field_simp
  ext i k
  rw [Matrix.mul_apply, Matrix.one_apply]
  simp only [Sigma, K, Matrix.of_apply]
  have expand : ∀ j, ((if i = j then F.theta i else 0) + F.lam i * F.lam j) *
      ((if j = k then 1 / F.theta j else 0) - F.c * F.a j * F.a k)
      = (if i = j then F.theta i * ((if j = k then 1 / F.theta j else 0) - F.c * F.a j * F.a k)
          else 0)
        + (if j = k then F.lam i * F.lam j / F.theta j else 0)
        - F.c * F.lam i * F.a k * (F.lam j * F.a j) := by
    intro j; split_ifs <;> ring
  rw [sum_congr rfl fun j _ => expand j, sum_sub_distrib, sum_add_distrib,
    sum_ite_eq, sum_ite_eq', ← mul_sum, hS]
  simp only [mem_univ, ite_true]
  have hθi := hθ i
  have hak : F.lam i * F.lam k / F.theta k = F.lam i * F.a k := by unfold a; ring
  have hta : F.theta i * F.a i = F.lam i := by unfold a; field_simp
  have hinv : F.theta i * (1 / F.theta i) = 1 := by field_simp
  rw [hak]
  split_ifs with hik
  · subst hik
    linear_combination hinv + (-(F.lam i * F.a i)) * hc + (-(F.c * F.a i)) * hta
  · linear_combination (-(F.lam i * F.a k)) * hc + (-(F.c * F.a k)) * hta

lemma Sigma_inv : F.Sigma⁻¹ = F.K := Matrix.inv_eq_right_inv F.Sigma_mul_K

lemma K_diag (i : ι) : F.K i i = (1 + F.S - F.t i) / (F.theta i * (1 + F.S)) := by
  have hθ := F.theta_pos i
  have h1 : (1 + F.S) ≠ 0 := by have := F.S_nonneg; positivity
  simp only [K, Matrix.of_apply, ite_true, c, a, t]
  field_simp

lemma K_off {i j : ι} (hij : i ≠ j) : F.K i j = -(F.c * F.a i * F.a j) := by
  simp [K, hij]

/-- **Partial correlations have product form** `ρᵢⱼ = uᵢ uⱼ`. -/
theorem pcor_eq {i j : ι} (hij : i ≠ j) : F.pcor i j = F.u i * F.u j := by
  have hθi := F.theta_pos i; have hθj := F.theta_pos j
  have hli := F.lam_pos i; have hlj := F.lam_pos j
  have hgi := F.gap_pos i; have hgj := F.gap_pos j
  have hti := F.t_pos i; have htj := F.t_pos j
  have hS := F.S_nonneg
  have hS1 : 0 < 1 + F.S := by linarith
  unfold pcor u
  rw [F.Sigma_inv, F.K_off hij, F.K_diag i, F.K_diag j, neg_neg,
    ← Real.sqrt_mul (by positivity)]
  set X := F.c * F.a i * F.a j with hX
  have hXpos : 0 < X := by
    simp only [hX, c, a]; positivity
  rw [← Real.sqrt_sq hXpos.le, ← Real.sqrt_div (by positivity)]
  congr 1
  simp only [hX, c, a, t]
  field_simp

/-- `u` ranks items exactly as `t` does. -/
lemma u_lt_iff {i j : ι} : F.u i < F.u j ↔ F.t i < F.t j := by
  have hgi := F.gap_pos i; have hgj := F.gap_pos j
  have hti := F.t_pos i; have htj := F.t_pos j
  unfold u
  rw [Real.sqrt_lt_sqrt_iff (by positivity), div_lt_div_iff₀ hgi hgj]
  constructor <;> intro h <;> nlinarith

/-- `t` ranks items exactly as the communality (squared standardized loading) does. -/
lemma t_lt_iff {i j : ι} : F.t i < F.t j ↔ F.h2 i < F.h2 j := by
  have hθi := F.theta_pos i; have hθj := F.theta_pos j
  have hli := F.lam_pos i; have hlj := F.lam_pos j
  unfold t h2
  rw [div_lt_div_iff₀ hθi hθj, div_lt_div_iff₀ (by positivity) (by positivity)]
  constructor <;> intro h <;> nlinarith

lemma u_lt_iff_h2 {i j : ι} : F.u i < F.u j ↔ F.h2 i < F.h2 j := F.u_lt_iff.trans F.t_lt_iff

lemma t_eq_of_h2_eq {i j : ι} (h : F.h2 i = F.h2 j) : F.t i = F.t j := by
  have hθi := F.theta_pos i; have hθj := F.theta_pos j
  have hli := F.lam_pos i; have hlj := F.lam_pos j
  unfold h2 at h; unfold t
  rw [div_eq_div_iff (by positivity) (by positivity)] at h
  rw [div_eq_div_iff (by positivity) (by positivity)]
  nlinarith

lemma u_eq_of_h2_eq {i j : ι} (h : F.h2 i = F.h2 j) : F.u i = F.u j := by
  unfold u; rw [F.t_eq_of_h2_eq h]

lemma u_le_of_h2_le {i j : ι} (h : F.h2 i ≤ F.h2 j) : F.u i ≤ F.u j := by
  rcases h.lt_or_eq with h | h
  · exact (F.u_lt_iff_h2.2 h).le
  · exact (F.u_eq_of_h2_eq h).le

/-- Edge lengths of the model's network, `1/|ρᵢⱼ|`, are those of the product network. -/
lemma edge_length_eq {i j : ι} (hij : i ≠ j) : 1 / |F.pcor i j| = len F.u i j := by
  rw [F.pcor_eq hij, abs_of_pos (mul_pos (F.u_pos i) (F.u_pos j))]; rfl

/-- **Strength centrality** of item `i` in the partial-correlation network. -/
noncomputable def pstrength (i : ι) : ℝ := ∑ j ∈ univ.erase i, |F.pcor i j|

lemma pstrength_eq (i : ι) : F.pstrength i = strength F.u i := by
  unfold pstrength strength
  refine sum_congr rfl fun j hj => ?_
  rw [F.pcor_eq (Ne.symm (ne_of_mem_erase hj)), abs_of_pos (mul_pos (F.u_pos i) (F.u_pos j))]

/-- **Theorem (strength bound).** In a one-factor network with `p ≥ 2` items, every node's
strength is less than `√(p - 1)`, whatever the loadings. (Numerically the bound is sharp: it is
approached when one item's signal dominates and the others grow together.) -/
theorem strength_lt_sqrt (i : ι) (hp : 2 ≤ Fintype.card ι) :
    F.pstrength i < Real.sqrt (Fintype.card ι - 1) := by
  rw [F.pstrength_eq]
  unfold strength
  set E := univ.erase i with hEdef
  have hp' : (2 : ℝ) ≤ Fintype.card ι := by exact_mod_cast hp
  have hE : (E.card : ℝ) = Fintype.card ι - 1 := by
    rw [hEdef, Finset.card_erase_of_mem (mem_univ i), card_univ, Nat.cast_sub (by omega)]
    simp
  have hu := F.u_pos
  have hti := F.t_pos i
  have hgap := F.gap_pos i
  have hSi : ∑ j ∈ E, F.t j = F.S - F.t i := by
    unfold S; exact Finset.sum_erase_eq_sub (mem_univ i)
  have hsq : ∑ j ∈ E, F.u j ^ 2 ≤ (F.S - F.t i) / (1 + F.t i) := by
    rw [← hSi, sum_div]
    refine sum_le_sum fun j hj => ?_
    have hij : j ≠ i := ne_of_mem_erase hj
    have hpair : F.t i + F.t j ≤ F.S := by
      unfold S
      rw [← Finset.sum_pair (Ne.symm hij)]
      exact Finset.sum_le_sum_of_subset_of_nonneg (subset_univ _) (fun k _ _ => (F.t_pos k).le)
    have htj := F.t_pos j
    unfold u
    rw [Real.sq_sqrt (div_nonneg htj.le (F.gap_pos j).le)]
    exact div_le_div_of_nonneg_left htj.le (by linarith) (by linarith)
  have hcs := Finset.sum_mul_sq_le_sq_mul_sq E (fun _ => (1 : ℝ)) F.u
  simp only [one_mul, one_pow, sum_const, nsmul_eq_mul, mul_one] at hcs
  rw [hE] at hcs
  have hui : F.u i ^ 2 = F.t i / (1 + F.S - F.t i) := by
    unfold u; rw [Real.sq_sqrt (div_nonneg hti.le hgap.le)]
  rw [← mul_sum]
  have hpos : 0 ≤ F.u i * ∑ j ∈ E, F.u j := mul_nonneg (hu i).le (sum_nonneg fun j _ => (hu j).le)
  rw [Real.lt_sqrt hpos]
  have hp1 : (0 : ℝ) < Fintype.card ι - 1 := by linarith
  have hfrac : F.t i / (1 + F.S - F.t i) * ((F.S - F.t i) / (1 + F.t i)) < 1 := by
    have hSt : 0 ≤ F.S - F.t i := by linarith [F.t_le_S i]
    rw [div_mul_div_comm, div_lt_one (by positivity)]
    nlinarith
  calc (F.u i * ∑ j ∈ E, F.u j) ^ 2 = F.u i ^ 2 * (∑ j ∈ E, F.u j) ^ 2 := by ring
    _ ≤ F.u i ^ 2 * ((Fintype.card ι - 1) * ∑ j ∈ E, F.u j ^ 2) :=
        mul_le_mul_of_nonneg_left hcs (sq_nonneg _)
    _ ≤ F.u i ^ 2 * ((Fintype.card ι - 1) * ((F.S - F.t i) / (1 + F.t i))) :=
        mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hsq hp1.le) (sq_nonneg _)
    _ = (Fintype.card ι - 1) * (F.t i / (1 + F.S - F.t i) * ((F.S - F.t i) / (1 + F.t i))) := by
        rw [hui]; ring
    _ < (Fintype.card ι - 1) * 1 := mul_lt_mul_of_pos_left hfrac hp1
    _ = Fintype.card ι - 1 := mul_one _

/-- **Theorem (strength).** With at least three items, strength ranks items exactly by
communality. -/
theorem strength_lt {i j : ι} (hij : i ≠ j) (h3 : ∃ m, m ≠ i ∧ m ≠ j) :
    F.pstrength i < F.pstrength j ↔ F.h2 i < F.h2 j := by
  rw [F.pstrength_eq, F.pstrength_eq]
  constructor
  · intro h
    by_contra hle
    rcases (not_lt.mp hle).lt_or_eq with hlt | heq
    · have := strength_lt_of_lt F.u_pos (Ne.symm hij) (F.u_lt_iff_h2.2 hlt)
        (by obtain ⟨m, h1, h2⟩ := h3; exact ⟨m, h2, h1⟩)
      linarith
    · have hu : F.u j = F.u i := F.u_eq_of_h2_eq heq
      have : strength F.u i = strength F.u j := by
        unfold strength
        have hj : j ∈ univ.erase i := mem_erase.2 ⟨Ne.symm hij, mem_univ _⟩
        have hi : i ∈ univ.erase j := mem_erase.2 ⟨hij, mem_univ _⟩
        rw [← add_sum_erase _ _ hj, ← add_sum_erase _ _ hi,
          show (univ.erase j).erase i = (univ.erase i).erase j from Finset.erase_right_comm, hu]
      linarith
  · exact fun h => strength_lt_of_lt F.u_pos hij (F.u_lt_iff_h2.2 h) h3

/-- **Theorem (closeness).** With shortest-path distances `1/|ρ|`, an item with higher
communality has strictly smaller total distance to the other items. -/
theorem farness_lt {i j M : ι} (hij : i ≠ j) (h3 : ∃ m, m ≠ i ∧ m ≠ j)
    (h : F.h2 i < F.h2 j) : farness F.u M j < farness F.u M i :=
  farness_lt_of_lt F.u_pos hij (F.u_lt_iff_h2.2 h) h3

/-- **Theorem (betweenness).** Let `M` be an item of maximal communality. Any item `v` of
strictly smaller communality lies on no shortest path: every walk with `v` as an interior
vertex is strictly longer than a simple path that avoids `v`. Hence `v` has betweenness 0. -/
theorem betweenness_zero {M v : ι} (hM : ∀ i, F.h2 i ≤ F.h2 M) (hv : F.h2 v < F.h2 M)
    (x y : ι) (l : List ι) (hvl : v ∈ l) :
    ∃ l' : List ι, v ∉ l' ∧ (∀ z ∈ l', z ≠ x ∧ z ≠ y) ∧
      walkLen F.u x l' y < walkLen F.u x l y := by
  have hMu : ∀ i, F.u i ≤ F.u M := fun i => F.u_le_of_h2_le (hM i)
  exact not_on_shortest_path F.u_pos hMu x y v (F.u_lt_iff_h2.2 hv) l hvl

end Model

end OneFactorNetwork

#print axioms OneFactorNetwork.Model.pcor_eq
#print axioms OneFactorNetwork.Model.strength_lt_sqrt
#print axioms OneFactorNetwork.Model.strength_lt
#print axioms OneFactorNetwork.Model.farness_lt
#print axioms OneFactorNetwork.Model.betweenness_zero
#print axioms OneFactorNetwork.dist_is_shortest
#print axioms OneFactorNetwork.via_top_le_iff
