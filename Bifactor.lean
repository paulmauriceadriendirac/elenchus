import Mathlib

/-!
# The sign of bridge edges in bifactor networks

A bifactor model has one general factor and one specific factor per group of items, all
mutually uncorrelated:
`Xᵢ = gᵢ G + hᵢ S_{blk i} + εᵢ`, with `Var εᵢ = θᵢ > 0`.

Write, for each group `b`, `Δ_b = 1 + ∑_{k∈b} hₖ²/θₖ` and `U_b = ∑_{k∈b} gₖhₖ/θₖ`, and let
`r_b = U_b / Δ_b` (a shrunken average of the group's ratios `g/h`). Define
`vᵢ = gᵢ - hᵢ · r_{blk i}`.

* `Sigma_inv` gives the exact precision matrix of the model.
* `S_ge_one` shows the Schur complement `S = 1 + ∑ gₖ²/θₖ - ∑_b U_b²/Δ_b` is at least 1
  (by Cauchy–Schwarz).
* `pcor_between`: for items `i`, `j` in **different** groups, the partial correlation
  equals a positive constant times `vᵢ vⱼ`. So its sign is exactly `sign(vᵢ) · sign(vⱼ)`.
* `pcor_neg_of`: an item whose `g/h` ratio falls below its group's `r_b` (so `vᵢ < 0`)
  has a **negative** partial correlation with every item `j` in another group that has
  `vⱼ > 0`, even though every loading and every correlation is positive.
* `example_negative_edge`: a concrete three-item bifactor model, all loadings positive,
  with a negative between-group partial correlation.
-/

open Finset
open scoped Matrix

set_option linter.unusedSectionVars false
set_option linter.deprecated false
set_option linter.unusedSimpArgs false

namespace Bifactor

/-- A bifactor model. `blk i` is item `i`'s group, `g` general loadings, `h` specific loadings,
`θ` unique variances. -/
structure Model (ι β : Type*) where
  blk : ι → β
  g : ι → ℝ
  h : ι → ℝ
  θ : ι → ℝ
  θ_pos : ∀ i, 0 < θ i

namespace Model

variable {ι β : Type*} [Fintype ι] [DecidableEq ι] [Fintype β] [DecidableEq β] (F : Model ι β)

noncomputable def Δ (b : β) : ℝ := 1 + ∑ k ∈ univ.filter (fun k => F.blk k = b), F.h k ^ 2 / F.θ k
noncomputable def U (b : β) : ℝ := ∑ k ∈ univ.filter (fun k => F.blk k = b), F.g k * F.h k / F.θ k
noncomputable def r (b : β) : ℝ := F.U b / F.Δ b
/-- Schur complement of the general factor. -/
noncomputable def S : ℝ := 1 + ∑ k, F.g k ^ 2 / F.θ k - ∑ b, F.U b ^ 2 / F.Δ b
/-- The item's general loading net of its group's specific factor. -/
noncomputable def v (i : ι) : ℝ := F.g i - F.h i * F.r (F.blk i)

/-- Model-implied covariance `Θ + ggᵀ + ∑_b h_b h_bᵀ`. -/
noncomputable def Sigma : Matrix ι ι ℝ := Matrix.of fun i j =>
  (if i = j then F.θ i else 0) + F.g i * F.g j + (if F.blk i = F.blk j then F.h i * F.h j else 0)

/-- Closed-form precision matrix. -/
noncomputable def K : Matrix ι ι ℝ := Matrix.of fun i j =>
  (if i = j then 1 / F.θ i else 0)
    - (F.v i * F.v j / F.S + (if F.blk i = F.blk j then F.h i * F.h j / F.Δ (F.blk i) else 0))
      / (F.θ i * F.θ j)

/-- Partial correlation of items `i`, `j` given all others. -/
noncomputable def pcor (i j : ι) : ℝ :=
  -(F.Sigma⁻¹ i j) / Real.sqrt (F.Sigma⁻¹ i i * F.Sigma⁻¹ j j)

/-! ### Basic facts -/

lemma Δ_sub_one (b : β) : ∑ k ∈ univ.filter (fun k => F.blk k = b), F.h k ^ 2 / F.θ k = F.Δ b - 1 := by
  unfold Δ; ring

lemma Δ_ge_one (b : β) : 1 ≤ F.Δ b := by
  unfold Δ
  have : 0 ≤ ∑ k ∈ univ.filter (fun k => F.blk k = b), F.h k ^ 2 / F.θ k :=
    sum_nonneg fun k _ => div_nonneg (sq_nonneg _) (F.θ_pos k).le
  linarith

lemma Δ_pos (b : β) : 0 < F.Δ b := lt_of_lt_of_le one_pos (F.Δ_ge_one b)

lemma rΔ (b : β) : F.r b * F.Δ b = F.U b := by
  unfold r; exact div_mul_cancel₀ _ (F.Δ_pos b).ne'

/-- `∑_{k∈b} hₖ vₖ / θₖ = r_b`. -/
lemma sum_hv (b : β) : ∑ k ∈ univ.filter (fun k => F.blk k = b), F.h k * F.v k / F.θ k = F.r b := by
  have : ∀ k ∈ univ.filter (fun k => F.blk k = b), F.h k * F.v k / F.θ k
      = F.g k * F.h k / F.θ k - F.r b * (F.h k ^ 2 / F.θ k) := by
    intro k hk
    rw [(mem_filter.1 hk).2.symm]
    unfold v; ring
  rw [sum_congr rfl this, sum_sub_distrib, ← mul_sum, Δ_sub_one]
  have := F.rΔ b
  unfold U at this
  linarith

/-- `∑ₖ gₖ vₖ / θₖ = S - 1`. -/
lemma sum_gv : ∑ k, F.g k * F.v k / F.θ k = F.S - 1 := by
  have h1 : ∀ k, F.g k * F.v k / F.θ k = F.g k ^ 2 / F.θ k - F.r (F.blk k) * (F.g k * F.h k / F.θ k) := by
    intro k; unfold v; ring
  have h2 : ∑ k, F.r (F.blk k) * (F.g k * F.h k / F.θ k) = ∑ b, F.U b ^ 2 / F.Δ b := by
    rw [← Finset.sum_fiberwise univ F.blk]
    refine sum_congr rfl fun b _ => ?_
    have : ∑ k ∈ univ.filter (fun k => F.blk k = b), F.r (F.blk k) * (F.g k * F.h k / F.θ k)
        = F.r b * F.U b := by
      rw [mul_comm (F.r b), U, sum_mul]
      refine sum_congr rfl fun k hk => ?_
      rw [(mem_filter.1 hk).2]; ring
    rw [this]
    unfold r
    rw [div_mul_eq_mul_div, ← sq]
  simp only [h1, sum_sub_distrib, h2]
  unfold S; ring

/-- **Schur complement.** `S ≥ 1`, by Cauchy–Schwarz within each group. -/
theorem S_ge_one : 1 ≤ F.S := by
  have hθ := F.θ_pos
  have key : ∀ b, F.U b ^ 2 / F.Δ b ≤ ∑ k ∈ univ.filter (fun k => F.blk k = b), F.g k ^ 2 / F.θ k := by
    intro b
    set s := univ.filter (fun k => F.blk k = b)
    have hcs := Finset.sum_mul_sq_le_sq_mul_sq s (fun k => F.g k / Real.sqrt (F.θ k))
      (fun k => F.h k / Real.sqrt (F.θ k))
    have e1 : ∀ k, F.g k / Real.sqrt (F.θ k) * (F.h k / Real.sqrt (F.θ k)) = F.g k * F.h k / F.θ k :=
      fun k => by rw [div_mul_div_comm, Real.mul_self_sqrt (hθ k).le]
    have e2 : ∀ k, (F.g k / Real.sqrt (F.θ k)) ^ 2 = F.g k ^ 2 / F.θ k :=
      fun k => by rw [div_pow, Real.sq_sqrt (hθ k).le]
    have e3 : ∀ k, (F.h k / Real.sqrt (F.θ k)) ^ 2 = F.h k ^ 2 / F.θ k :=
      fun k => by rw [div_pow, Real.sq_sqrt (hθ k).le]
    simp only [e1, e2, e3] at hcs
    rw [Δ_sub_one] at hcs
    have hA : 0 ≤ ∑ k ∈ s, F.g k ^ 2 / F.θ k := sum_nonneg fun k _ => div_nonneg (sq_nonneg _) (hθ k).le
    have hΔ := F.Δ_ge_one b
    rw [div_le_iff₀ (F.Δ_pos b)]
    unfold U
    nlinarith
  have hsum : ∑ b, F.U b ^ 2 / F.Δ b ≤ ∑ k, F.g k ^ 2 / F.θ k := by
    calc ∑ b, F.U b ^ 2 / F.Δ b
        ≤ ∑ b, ∑ k ∈ univ.filter (fun k => F.blk k = b), F.g k ^ 2 / F.θ k := sum_le_sum fun b _ => key b
      _ = ∑ k, F.g k ^ 2 / F.θ k := Finset.sum_fiberwise univ F.blk _
  unfold S; linarith

lemma S_pos : 0 < F.S := lt_of_lt_of_le one_pos F.S_ge_one

/-! ### The precision matrix -/

/-- `∑ⱼ gⱼ Kⱼₖ` in closed form. -/
lemma sum_gK (k : ι) : ∑ j, F.g j * F.K j k = F.g k / F.θ k
    - F.v k / (F.S * F.θ k) * (F.S - 1) - F.h k / (F.Δ (F.blk k) * F.θ k) * F.U (F.blk k) := by
  have hθ := F.θ_pos
  have hS := F.S_pos.ne'
  have hΔ := (F.Δ_pos (F.blk k)).ne'
  have expand : ∀ j, F.g j * F.K j k
      = (if j = k then F.g k / F.θ k else 0)
        - F.v k / (F.S * F.θ k) * (F.g j * F.v j / F.θ j)
        - (if F.blk j = F.blk k then F.h k / (F.Δ (F.blk k) * F.θ k) * (F.g j * F.h j / F.θ j) else 0) := by
    intro j
    have := (hθ j).ne'; have := (hθ k).ne'
    simp only [K, Matrix.of_apply]
    by_cases hjk : j = k
    · subst hjk; simp only [ite_true]; field_simp; ring
    · by_cases hb : F.blk j = F.blk k
      · simp only [hjk, hb, ite_false, ite_true]; field_simp; ring
      · simp only [hjk, hb, ite_false]; field_simp; ring
  rw [sum_congr rfl fun j _ => expand j, sum_sub_distrib, sum_sub_distrib, sum_ite_eq',
    ← mul_sum, F.sum_gv, ← sum_filter, ← mul_sum]
  simp only [mem_univ, ite_true]
  rfl

/-- `∑_{j ∈ b} hⱼ Kⱼₖ` in closed form. -/
lemma sum_hK (b : β) (k : ι) :
    ∑ j ∈ univ.filter (fun j => F.blk j = b), F.h j * F.K j k
      = (if F.blk k = b then F.h k / F.θ k else 0)
        - F.v k / (F.S * F.θ k) * F.r b
        - (if F.blk k = b then F.h k / (F.Δ b * F.θ k) * (F.Δ b - 1) else 0) := by
  have hθ := F.θ_pos
  have hS := F.S_pos.ne'
  have expand : ∀ j ∈ univ.filter (fun j => F.blk j = b), F.h j * F.K j k
      = (if j = k then F.h k / F.θ k else 0)
        - F.v k / (F.S * F.θ k) * (F.h j * F.v j / F.θ j)
        - (if F.blk k = b then F.h k / (F.Δ b * F.θ k) * (F.h j ^ 2 / F.θ j) else 0) := by
    intro j hj
    have hjb := (mem_filter.1 hj).2
    have := (hθ j).ne'; have := (hθ k).ne'; have := (F.Δ_pos b).ne'
    simp only [K, Matrix.of_apply]
    by_cases hjk : j = k
    · subst hjk; simp only [ite_true, hjb]; field_simp; ring
    · by_cases hb : F.blk k = b
      · have hjk' : F.blk j = F.blk k := by rw [hjb, hb]
        simp only [hjk, hjk', hb, ite_false, ite_true]; field_simp; ring
      · have hjk' : ¬ F.blk j = F.blk k := by rw [hjb]; exact fun h => hb h.symm
        simp only [hjk, hjk', hb, ite_false]; field_simp; ring
  rw [sum_congr rfl expand, sum_sub_distrib, sum_sub_distrib, ← mul_sum, F.sum_hv]
  congr 1
  · congr 1
    rw [sum_ite_eq']
    by_cases hb : F.blk k = b
    · simp [hb]
    · simp [hb]
  · by_cases hb : F.blk k = b
    · simp only [hb, ite_true]; rw [← mul_sum, Δ_sub_one]
    · simp [hb]

theorem Sigma_mul_K : F.Sigma * F.K = 1 := by
  have hθ := F.θ_pos
  have hS := F.S_pos.ne'
  ext i k
  rw [Matrix.mul_apply, Matrix.one_apply]
  have split : ∀ j, F.Sigma i j * F.K j k
      = (if i = j then F.θ i * F.K j k else 0) + F.g i * (F.g j * F.K j k)
        + (if F.blk j = F.blk i then F.h i * (F.h j * F.K j k) else 0) := by
    intro j
    simp only [Sigma, Matrix.of_apply]
    by_cases hij : i = j
    · subst hij; simp only [ite_true]; ring
    · by_cases hb : F.blk j = F.blk i
      · simp only [hij, hb, ite_false, ite_true]; ring
      · have hb' : ¬ F.blk i = F.blk j := fun h => hb h.symm
        simp only [hij, hb, hb', ite_false]; ring
  rw [sum_congr rfl fun j _ => split j, sum_add_distrib, sum_add_distrib, sum_ite_eq,
    ← mul_sum, F.sum_gK, ← sum_filter, ← mul_sum, F.sum_hK]
  simp only [mem_univ, ite_true]
  have hθi := (hθ i).ne'; have hθk := (hθ k).ne'
  have hΔ := (F.Δ_pos (F.blk k)).ne'
  have hv : F.v i = F.g i - F.h i * F.r (F.blk i) := rfl
  have hvk : F.v k = F.g k - F.h k * F.r (F.blk k) := rfl
  have hrk := F.rΔ (F.blk k)
  simp only [K, Matrix.of_apply]
  by_cases hik : i = k
  · subst hik
    simp only [ite_true]
    field_simp
    rw [hv]
    linear_combination (F.S * F.g i * F.h i) * hrk
  · by_cases hb : F.blk k = F.blk i
    · simp only [hik, hb, ite_false, ite_true]
      rw [hb] at hrk hΔ hvk
      field_simp
      rw [hv, hvk]
      linear_combination (F.S * F.g i * F.h k) * hrk
    · have hb' : ¬ F.blk i = F.blk k := fun h => hb h.symm
      simp only [hik, hb, hb', ite_false]
      field_simp
      rw [hv, hvk]
      linear_combination (F.S * F.g i * F.h k) * hrk

lemma Sigma_inv : F.Sigma⁻¹ = F.K := Matrix.inv_eq_right_inv F.Sigma_mul_K

/-- Loadings as a matrix: column `none` is the general factor, column `some b` group `b`. -/
def L : Matrix ι (Option β) ℝ := Matrix.of fun i c =>
  c.elim (F.g i) (fun b => if F.blk i = b then F.h i else 0)

lemma Sigma_eq : F.Sigma = Matrix.diagonal F.θ + F.L * F.Lᴴ := by
  ext i j
  simp only [Sigma, L, Matrix.of_apply, Matrix.add_apply, Matrix.diagonal_apply, Matrix.mul_apply,
    Matrix.conjTranspose_apply, star_trivial, Fintype.sum_option, Option.elim_none,
    Option.elim_some, ite_mul, zero_mul, sum_ite_eq, mem_univ, ite_true]
  by_cases hb : F.blk i = F.blk j
  · simp only [hb, ite_true]; ring
  · have hb' : ¬ F.blk j = F.blk i := fun h => hb h.symm
    simp only [hb, hb', ite_false]; ring

lemma Sigma_pd : F.Sigma.PosDef := by
  rw [F.Sigma_eq]
  exact (Matrix.posDef_diagonal_iff.2 F.θ_pos).add_posSemidef
    (Matrix.posSemidef_self_mul_conjTranspose F.L)

lemma K_diag_pos (i : ι) : 0 < F.K i i := by
  rw [← F.Sigma_inv]; exact F.Sigma_pd.inv.diag_pos

lemma K_between {i j : ι} (hb : F.blk i ≠ F.blk j) :
    F.K i j = -(F.v i * F.v j / F.S) / (F.θ i * F.θ j) := by
  have hij : i ≠ j := fun h => hb (by rw [h])
  simp only [K, Matrix.of_apply, hij, hb, ite_false]
  ring

/-! ### The sign rule -/

/-- **Between-group partial correlations factor through `v`.** -/
theorem pcor_between {i j : ι} (hb : F.blk i ≠ F.blk j) :
    F.pcor i j = (F.v i * F.v j) / (F.S * F.θ i * F.θ j * Real.sqrt (F.K i i * F.K j j)) := by
  unfold pcor
  rw [F.Sigma_inv, F.K_between hb]
  have := F.S_pos.ne'; have := (F.θ_pos i).ne'; have := (F.θ_pos j).ne'
  have := (Real.sqrt_pos.2 (mul_pos (F.K_diag_pos i) (F.K_diag_pos j))).ne'
  field_simp

lemma between_scale_pos (i j : ι) : 0 < F.S * F.θ i * F.θ j * Real.sqrt (F.K i i * F.K j j) := by
  have := F.S_pos; have := F.θ_pos i; have := F.θ_pos j
  have := Real.sqrt_pos.2 (mul_pos (F.K_diag_pos i) (F.K_diag_pos j))
  positivity

/-- **Sign rule.** For items in different groups, the partial correlation is positive iff
`vᵢ vⱼ > 0` and negative iff `vᵢ vⱼ < 0`. -/
theorem pcor_sign {i j : ι} (hb : F.blk i ≠ F.blk j) :
    (0 < F.pcor i j ↔ 0 < F.v i * F.v j) ∧ (F.pcor i j < 0 ↔ F.v i * F.v j < 0) := by
  rw [F.pcor_between hb]
  have hc := F.between_scale_pos i j
  refine ⟨div_pos_iff_of_pos_right hc, fun h => ?_, fun h => div_neg_of_neg_of_pos h hc⟩
  by_contra h'
  exact absurd h (not_lt.2 (div_nonneg (not_lt.1 h') hc.le))

/-- `vᵢ < 0` exactly when the item's ratio `gᵢ/hᵢ` is below its group's `r_b`. -/
lemma v_neg_iff {i : ι} (hh : 0 < F.h i) : F.v i < 0 ↔ F.g i / F.h i < F.r (F.blk i) := by
  unfold v
  rw [div_lt_iff₀ hh]
  constructor <;> intro h <;> linarith

/-- **Negative bridges.** An item whose `g/h` ratio is below its group's `r_b` has a negative
partial correlation with every item of another group whose `v` is positive. -/
theorem pcor_neg_of {i j : ι} (hb : F.blk i ≠ F.blk j) (hh : 0 < F.h i)
    (hi : F.g i / F.h i < F.r (F.blk i)) (hj : 0 < F.v j) : F.pcor i j < 0 :=
  (F.pcor_sign hb).2.2 (mul_neg_of_neg_of_pos ((F.v_neg_iff hh).2 hi) hj)

/-- With positive loadings every model-implied covariance is positive (a positive manifold). -/
lemma Sigma_pos (hg : ∀ i, 0 < F.g i) (hh : ∀ i, 0 ≤ F.h i) (i j : ι) : 0 < F.Sigma i j := by
  simp only [Sigma, Matrix.of_apply]
  have h1 : 0 < F.g i * F.g j := mul_pos (hg i) (hg j)
  have h2 : 0 ≤ (if i = j then F.θ i else 0) := by split_ifs; exact (F.θ_pos i).le; exact le_rfl
  have h3 : 0 ≤ (if F.blk i = F.blk j then F.h i * F.h j else 0) := by
    split_ifs; exact mul_nonneg (hh i) (hh j); exact le_rfl
  linarith

/-! ### Higher-order models: only positive bridges -/

/-- **Proportional loadings ⇒ positive bridges.** If within each group the general and specific
loadings are proportional, `gᵢ = ρ_b hᵢ` with `ρ_b > 0` and `hᵢ > 0`, then every between-group
partial correlation is positive. -/
theorem pcor_pos_of_proportional (ρ : β → ℝ) (hρ : ∀ b, 0 < ρ b) (hh : ∀ i, 0 < F.h i)
    (hg : ∀ i, F.g i = ρ (F.blk i) * F.h i) {i j : ι} (hb : F.blk i ≠ F.blk j) :
    0 < F.pcor i j := by
  have hU : ∀ b, F.U b = ρ b * (F.Δ b - 1) := by
    intro b
    unfold U
    rw [← Δ_sub_one, mul_sum]
    refine sum_congr rfl fun k hk => ?_
    rw [hg k, (mem_filter.1 hk).2]; ring
  have hv : ∀ i, F.v i = F.h i * ρ (F.blk i) / F.Δ (F.blk i) := by
    intro i
    have := (F.Δ_pos (F.blk i)).ne'
    unfold v r
    rw [hU, hg i]
    field_simp
    ring
  have hvpos : ∀ i, 0 < F.v i := fun i => by
    rw [hv]
    have := hh i; have := hρ (F.blk i); have := F.Δ_pos (F.blk i)
    positivity
  exact (F.pcor_sign hb).1.2 (mul_pos (hvpos i) (hvpos j))

end Model

/-- **Schmid–Leiman.** A higher-order factor model: item `i` loads `l i` on its group factor
`blk i`; group factor `b` loads `γ b` on `g` with residual variance `ψ b`. As a bifactor model
it has `gᵢ = γ_b lᵢ` and `hᵢ = √ψ_b · lᵢ`. -/
noncomputable def ofHigherOrder {ι β : Type*} (blk : ι → β) (l : ι → ℝ) (γ ψ : β → ℝ)
    (θ : ι → ℝ) (hθ : ∀ i, 0 < θ i) : Model ι β where
  blk := blk
  g := fun i => γ (blk i) * l i
  h := fun i => Real.sqrt (ψ (blk i)) * l i
  θ := θ
  θ_pos := hθ

section HigherOrder

variable {ι β : Type*} [Fintype ι] [DecidableEq ι] [Fintype β] [DecidableEq β]
  (blk : ι → β) (l : ι → ℝ) (γ ψ : β → ℝ) (θ : ι → ℝ) (hθ : ∀ i, 0 < θ i)

/-- Its covariance is the higher-order model's: `Θ + Λ (γγᵀ + Ψ) Λᵀ`. -/
lemma ofHigherOrder_Sigma (hψ : ∀ b, 0 ≤ ψ b) (i j : ι) :
    (ofHigherOrder blk l γ ψ θ hθ).Sigma i j
      = (if i = j then θ i else 0)
        + l i * l j * (γ (blk i) * γ (blk j) + if blk i = blk j then ψ (blk i) else 0) := by
  simp only [Model.Sigma, ofHigherOrder, Matrix.of_apply]
  by_cases hb : blk i = blk j
  · simp only [hb, ite_true]
    rw [show Real.sqrt (ψ (blk j)) * l i * (Real.sqrt (ψ (blk j)) * l j)
        = (Real.sqrt (ψ (blk j)) * Real.sqrt (ψ (blk j))) * (l i * l j) by ring,
      Real.mul_self_sqrt (hψ _)]
    ring
  · simp only [hb, ite_false]; ring

/-- **Theorem (higher-order g ⇒ positive bridges).** In a higher-order factor model with positive
loadings and positive group residual variances, every partial correlation between items of
different groups is positive. Contrast `pcor_neg_of`: general bifactor models routinely produce
negative bridges. -/
theorem higherOrder_bridges_pos (hl : ∀ i, 0 < l i) (hγ : ∀ b, 0 < γ b) (hψ : ∀ b, 0 < ψ b)
    {i j : ι} (hb : blk i ≠ blk j) : 0 < (ofHigherOrder blk l γ ψ θ hθ).pcor i j := by
  refine (ofHigherOrder blk l γ ψ θ hθ).pcor_pos_of_proportional
    (fun b => γ b / Real.sqrt (ψ b)) (fun b => div_pos (hγ b) (Real.sqrt_pos.2 (hψ b)))
    (fun i => mul_pos (Real.sqrt_pos.2 (hψ _)) (hl i)) (fun i => ?_) hb
  simp only [ofHigherOrder]
  have := (Real.sqrt_pos.2 (hψ (blk i))).ne'
  field_simp

end HigherOrder

/-! ### A concrete negative bridge -/

/-- Three items with unit variances: items 0 and 1 form group 0, item 2 forms group 1.
`(g, h) = (.6, .2), (.1, .8), (.7, .5)`. All loadings and all correlations are positive. -/
noncomputable def ex : Model (Fin 3) (Fin 2) where
  blk := ![0, 0, 1]
  g := ![3/5, 1/10, 7/10]
  h := ![1/5, 4/5, 1/2]
  θ := ![3/5, 7/20, 13/50]
  θ_pos := by intro i; fin_cases i <;> norm_num

lemma ex_v1 : ex.v 1 = -7/380 := by
  simp [Model.v, Model.r, Model.U, Model.Δ, ex, Finset.sum_filter, Fin.sum_univ_three]
  norm_num

lemma ex_v2 : ex.v 2 = 91/255 := by
  simp [Model.v, Model.r, Model.U, Model.Δ, ex, Finset.sum_filter, Fin.sum_univ_three]
  norm_num

/-- **Example.** In this all-positive bifactor model, items 1 and 2 have a negative partial
correlation. -/
theorem example_negative_edge :
    (∀ i j, 0 < ex.Sigma i j) ∧ (∀ i, 0 < ex.g i ∧ 0 < ex.h i) ∧ ex.pcor 1 2 < 0 := by
  refine ⟨ex.Sigma_pos ?_ ?_, ?_, ?_⟩
  · intro i; fin_cases i <;> norm_num [ex]
  · intro i; fin_cases i <;> norm_num [ex]
  · intro i; fin_cases i <;> norm_num [ex]
  · refine (ex.pcor_sign (by simp [ex])).2.2 ?_
    rw [ex_v1, ex_v2]; norm_num

end Bifactor

#print axioms Bifactor.Model.pcor_sign
#print axioms Bifactor.Model.pcor_neg_of
#print axioms Bifactor.Model.S_ge_one
#print axioms Bifactor.example_negative_edge
#print axioms Bifactor.higherOrder_bridges_pos
