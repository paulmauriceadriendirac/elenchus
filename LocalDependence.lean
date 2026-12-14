import Mathlib

/-!
# Local dependence flips network edges

One factor with correlated residuals: `Σ = λλᵀ + D`, with `D` positive definite (a CFA model
with residual covariances). The network is the matrix of population partial correlations.

* `Model.Sigma_inv` (Sherman–Morrison): `Σ⁻¹ = D⁻¹ − x xᵀ/(1 + λᵀx)`, where `x = D⁻¹λ` are the
  *effective loadings*.
* `Model.pcor_sign`: for items `i ≠ j` whose residual precision entry `(D⁻¹)ᵢⱼ` is zero, the
  edge has the sign of `xᵢxⱼ`.
* `doublet_edge_neg_iff`: one residual covariance `ψ` between items `a` and `b` (residual
  variances `θ`). For every other item `c`, the edge `a–c` is negative iff `θ_b λ_a < ψ λ_b`. A
  single correlated residual between a weak item `a` and a strong item `b` makes **every** edge
  from `a` to the rest of the network negative once the residual correlation exceeds
  `√(θ_b/θ_a) · λ_a/λ_b`. With standardized loadings `.4` and `.8` that threshold is `.33`.
  `doublet_b_edges_pos`: the edges of `b` stay positive.
-/

open Finset Matrix
open scoped Matrix

set_option linter.unusedSectionVars false
set_option linter.unusedSimpArgs false
set_option linter.deprecated false

namespace LocalDependence

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- One factor with loadings `lam` and residual covariance matrix `D`. -/
structure Model (ι : Type*) [Fintype ι] [DecidableEq ι] where
  lam : ι → ℝ
  D : Matrix ι ι ℝ
  D_pd : D.PosDef

namespace Model

variable (F : Model ι)

noncomputable def Sigma : Matrix ι ι ℝ := Matrix.of fun i j => F.lam i * F.lam j + F.D i j

/-- Effective loadings `x = D⁻¹λ`. -/
noncomputable def x : ι → ℝ := F.D⁻¹ *ᵥ F.lam

noncomputable def s : ℝ := ∑ i, F.lam i * F.x i

noncomputable def K : Matrix ι ι ℝ :=
  Matrix.of fun i j => F.D⁻¹ i j - F.x i * F.x j / (1 + F.s)

/-- Partial correlation of items `i` and `j` given all others. -/
noncomputable def pcor (i j : ι) : ℝ :=
  -(F.Sigma⁻¹ i j) / Real.sqrt (F.Sigma⁻¹ i i * F.Sigma⁻¹ j j)

lemma D_unit : IsUnit F.D.det := isUnit_iff_ne_zero.2 F.D_pd.det_pos.ne'

lemma Dinv_symm (i j : ι) : F.D⁻¹ i j = F.D⁻¹ j i := by
  have := F.D_pd.inv.isHermitian.apply j i
  simpa using this

lemma D_symm (i j : ι) : F.D i j = F.D j i := by
  have := F.D_pd.isHermitian.apply j i
  simpa using this

lemma D_Dinv (i k : ι) : ∑ j, F.D i j * F.D⁻¹ j k = if i = k then 1 else 0 := by
  have := congrFun (congrFun (Matrix.mul_nonsing_inv F.D F.D_unit) i) k
  rw [Matrix.mul_apply, Matrix.one_apply] at this
  exact this

lemma Dinv_D (i k : ι) : ∑ j, F.D⁻¹ i j * F.D j k = if i = k then 1 else 0 := by
  have := congrFun (congrFun (Matrix.nonsing_inv_mul F.D F.D_unit) i) k
  rw [Matrix.mul_apply, Matrix.one_apply] at this
  exact this

lemma D_x (i : ι) : ∑ j, F.D i j * F.x j = F.lam i := by
  have h : F.D *ᵥ F.x = F.lam := by
    rw [x, Matrix.mulVec_mulVec, Matrix.mul_nonsing_inv _ F.D_unit, Matrix.one_mulVec]
  have := congrFun h i
  simpa [Matrix.mulVec, dotProduct] using this

lemma lam_Dinv (k : ι) : ∑ j, F.lam j * F.D⁻¹ j k = F.x k := by
  simp only [x, Matrix.mulVec, dotProduct]
  refine sum_congr rfl fun j _ => ?_
  rw [F.Dinv_symm j k, mul_comm]

lemma s_nonneg : 0 ≤ F.s := by
  by_cases h : F.lam = 0
  · simp [s, h]
  · have := (Matrix.posDef_iff_dotProduct_mulVec.1 F.D_pd.inv).2 h
    simp only [dotProduct, star_trivial] at this
    exact this.le

lemma Sigma_mul_K : F.Sigma * F.K = 1 := by
  have hs : (1 : ℝ) + F.s ≠ 0 := by linarith [F.s_nonneg]
  ext i k
  rw [Matrix.mul_apply, Matrix.one_apply]
  simp only [Sigma, K, Matrix.of_apply]
  have expand : ∀ j, (F.lam i * F.lam j + F.D i j) * (F.D⁻¹ j k - F.x j * F.x k / (1 + F.s))
      = F.lam i * (F.lam j * F.D⁻¹ j k) - F.lam i * F.x k / (1 + F.s) * (F.lam j * F.x j)
        + F.D i j * F.D⁻¹ j k - F.x k / (1 + F.s) * (F.D i j * F.x j) := by
    intro j; ring
  rw [sum_congr rfl fun j _ => expand j, sum_sub_distrib, sum_add_distrib, sum_sub_distrib,
    ← mul_sum, ← mul_sum, ← mul_sum, F.lam_Dinv, F.D_Dinv, F.D_x]
  have hsdef : ∑ j, F.lam j * F.x j = F.s := rfl
  rw [hsdef]
  field_simp
  ring

lemma Sigma_inv : F.Sigma⁻¹ = F.K := Matrix.inv_eq_right_inv F.Sigma_mul_K

lemma Sigma_pd : F.Sigma.PosDef := by
  rw [Matrix.posDef_iff_dotProduct_mulVec]
  refine ⟨?_, fun v hv => ?_⟩
  · ext i j
    simp only [Matrix.conjTranspose_apply, Sigma, Matrix.of_apply, star_trivial]
    rw [F.D_symm j i]; ring
  · have hD := (Matrix.posDef_iff_dotProduct_mulVec.1 F.D_pd).2 hv
    have e : star v ⬝ᵥ (F.Sigma *ᵥ v) = (∑ i, F.lam i * v i) ^ 2 + star v ⬝ᵥ (F.D *ᵥ v) := by
      simp only [dotProduct, Matrix.mulVec, Sigma, Matrix.of_apply, star_trivial, add_mul,
        sum_add_distrib, mul_add]
      rw [sq, sum_mul_sum]
      congr 1
      refine sum_congr rfl fun i _ => ?_
      rw [mul_sum]
      refine sum_congr rfl fun j _ => ?_
      ring
    rw [e]
    positivity

lemma K_diag_pos (i : ι) : 0 < F.K i i := by
  rw [← F.Sigma_inv]; exact F.Sigma_pd.inv.diag_pos

/-- **Theorem.** If the residual precision `(D⁻¹)ᵢⱼ` vanishes, the edge `i–j` is a positive
multiple of `xᵢxⱼ`, where `x = D⁻¹λ`. -/
theorem pcor_eq {i j : ι} (h0 : F.D⁻¹ i j = 0) :
    F.pcor i j = F.x i * F.x j / ((1 + F.s) * Real.sqrt (F.K i i * F.K j j)) := by
  unfold pcor
  rw [F.Sigma_inv]
  simp only [K, Matrix.of_apply, h0, zero_sub, neg_div, neg_neg, div_div]

theorem pcor_sign {i j : ι} (h0 : F.D⁻¹ i j = 0) :
    (F.pcor i j < 0 ↔ F.x i * F.x j < 0) ∧ (0 < F.pcor i j ↔ 0 < F.x i * F.x j) := by
  rw [F.pcor_eq h0]
  have hden : 0 < (1 + F.s) * Real.sqrt (F.K i i * F.K j j) :=
    mul_pos (by linarith [F.s_nonneg]) (Real.sqrt_pos.2 (mul_pos (F.K_diag_pos i) (F.K_diag_pos j)))
  refine ⟨⟨fun h => ?_, fun h => div_neg_of_neg_of_pos h hden⟩, div_pos_iff_of_pos_right hden⟩
  by_contra h'
  exact absurd h (not_lt.2 (div_nonneg (not_lt.mp h') hden.le))

end Model

/-! ## A single correlated residual -/

/-- Residual covariance matrix with variances `θ` and one covariance `ψ` between `a` and `b`. -/
noncomputable def doubletD (θ : ι → ℝ) (a b : ι) (ψ : ℝ) : Matrix ι ι ℝ :=
  Matrix.of fun i j =>
    (if i = j then θ i else 0) + (if i = a ∧ j = b then ψ else 0) + (if i = b ∧ j = a then ψ else 0)

lemma doubletD_pd {θ : ι → ℝ} (hθ : ∀ i, 0 < θ i) {a b : ι} (hab : a ≠ b) {ψ : ℝ}
    (hψ : ψ ^ 2 < θ a * θ b) : (doubletD θ a b ψ).PosDef := by
  rw [Matrix.posDef_iff_dotProduct_mulVec]
  refine ⟨?_, fun v hv => ?_⟩
  · ext i j
    simp only [Matrix.conjTranspose_apply, doubletD, Matrix.of_apply, star_trivial]
    by_cases hij : i = j
    · subst hij; simp
    · have hji : ¬ j = i := fun h => hij h.symm
      simp only [hij, hji, ite_false, zero_add]
      by_cases h1 : j = a ∧ i = b
      · simp [h1, hab, hab.symm]
      · by_cases h2 : j = b ∧ i = a
        · simp [h2, hab, hab.symm]
        · simp only [h1, h2, ite_false]
          have h3 : ¬ (i = a ∧ j = b) := fun h => h2 ⟨h.2, h.1⟩
          have h4 : ¬ (i = b ∧ j = a) := fun h => h1 ⟨h.2, h.1⟩
          simp [h3, h4]
  · have hmv : ∀ i, (doubletD θ a b ψ *ᵥ v) i
        = θ i * v i + (if i = a then ψ * v b else 0) + (if i = b then ψ * v a else 0) := by
      intro i
      simp only [Matrix.mulVec, dotProduct, doubletD, Matrix.of_apply, add_mul, sum_add_distrib,
        ite_mul, zero_mul, sum_ite_eq, mem_univ, ite_true]
      by_cases hia : i = a
      · have hib : ¬ i = b := fun h => hab (hia ▸ h)
        simp [hia, hib, hab]
      · by_cases hib : i = b
        · simp [hia, hib, Ne.symm hab]
        · simp [hia, hib]
    have e : star v ⬝ᵥ (doubletD θ a b ψ *ᵥ v) = ∑ i, θ i * v i ^ 2 + 2 * ψ * v a * v b := by
      simp only [dotProduct, star_trivial, hmv, mul_add, sum_add_distrib, mul_ite, mul_zero,
        sum_ite_eq', mem_univ, ite_true]
      rw [sum_congr rfl fun i _ => (by ring : v i * (θ i * v i) = θ i * v i ^ 2)]
      ring
    rw [e]
    have hsplit : ∑ i, θ i * v i ^ 2 = θ a * v a ^ 2 + θ b * v b ^ 2
        + ∑ i ∈ (univ.erase a).erase b, θ i * v i ^ 2 := by
      rw [← add_sum_erase _ _ (mem_univ a),
        ← add_sum_erase _ _ (mem_erase.2 ⟨hab.symm, mem_univ b⟩)]
      ring
    rw [hsplit]
    have hrest : 0 ≤ ∑ i ∈ (univ.erase a).erase b, θ i * v i ^ 2 :=
      sum_nonneg fun i _ => mul_nonneg (hθ i).le (sq_nonneg _)
    have ha := hθ a
    have hb := hθ b
    have hquad : 0 ≤ θ a * v a ^ 2 + θ b * v b ^ 2 + 2 * ψ * v a * v b := by
      nlinarith [sq_nonneg (θ a * v a + ψ * v b), sq_nonneg (v b)]
    by_cases hab0 : v a = 0 ∧ v b = 0
    · obtain ⟨hva, hvb⟩ := hab0
      obtain ⟨k, hk⟩ : ∃ k, v k ≠ 0 := by
        by_contra hcon
        push Not at hcon
        exact hv (funext hcon)
      have hka : k ≠ a := fun h => hk (h ▸ hva)
      have hkb : k ≠ b := fun h => hk (h ▸ hvb)
      have hkpos : 0 < θ k * v k ^ 2 := mul_pos (hθ k) (lt_of_le_of_ne (sq_nonneg _) (Ne.symm (pow_ne_zero 2 hk)))
      have := single_le_sum (f := fun i => θ i * v i ^ 2) (fun i _ => mul_nonneg (hθ i).le
        (sq_nonneg _)) (mem_erase.2 ⟨hkb, mem_erase.2 ⟨hka, mem_univ k⟩⟩)
      rw [hva, hvb]
      nlinarith
    · have hstrict : 0 < θ a * v a ^ 2 + θ b * v b ^ 2 + 2 * ψ * v a * v b := by
        rcases not_and_or.1 hab0 with h | h
        · have hva : 0 < v a ^ 2 := lt_of_le_of_ne (sq_nonneg _) (Ne.symm (pow_ne_zero 2 h))
          nlinarith [sq_nonneg (θ b * v b + ψ * v a), mul_pos (sub_pos.2 hψ) hva]
        · have hvb : 0 < v b ^ 2 := lt_of_le_of_ne (sq_nonneg _) (Ne.symm (pow_ne_zero 2 h))
          nlinarith [sq_nonneg (θ a * v a + ψ * v b), mul_pos (sub_pos.2 hψ) hvb]
      linarith

/-- The one-factor model with a single correlated residual. -/
noncomputable def doublet (lam θ : ι → ℝ) (hθ : ∀ i, 0 < θ i) {a b : ι} (hab : a ≠ b) (ψ : ℝ)
    (hψ : ψ ^ 2 < θ a * θ b) : Model ι where
  lam := lam
  D := doubletD θ a b ψ
  D_pd := doubletD_pd hθ hab hψ

section Doublet

variable (lam θ : ι → ℝ) (hθ : ∀ i, 0 < θ i) {a b : ι} (hab : a ≠ b) (ψ : ℝ)
  (hψ : ψ ^ 2 < θ a * θ b)

/-- Residual precision vanishes between `a` and any item outside the pair. -/
lemma doublet_Dinv_zero {c : ι} (hca : c ≠ a) (hcb : c ≠ b) :
    (doublet lam θ hθ hab ψ hψ).D⁻¹ a c = 0 := by
  set F := doublet lam θ hθ hab ψ hψ
  have h := F.Dinv_D a c
  have hcol : ∀ j, F.D j c = if j = c then θ c else 0 := by
    intro j
    simp only [F, doublet, doubletD, Matrix.of_apply]
    by_cases hjc : j = c
    · subst hjc; simp [hca, hcb]
    · simp [hjc, hca, hcb]
  simp only [hcol, mul_ite, mul_zero, sum_ite_eq', mem_univ, ite_true] at h
  rw [if_neg (Ne.symm hca)] at h
  have := hθ c
  rcases mul_eq_zero.1 h with h1 | h1
  · exact h1
  · linarith

lemma doublet_x_other {c : ι} (hca : c ≠ a) (hcb : c ≠ b) :
    (doublet lam θ hθ hab ψ hψ).x c = lam c / θ c := by
  set F := doublet lam θ hθ hab ψ hψ
  have h := F.D_x c
  have hrow : ∀ j, F.D c j = if c = j then θ c else 0 := by
    intro j
    simp only [F, doublet, doubletD, Matrix.of_apply]
    simp [hca, hcb]
  simp only [hrow, ite_mul, zero_mul, sum_ite_eq, mem_univ, ite_true] at h
  have hl : F.lam c = lam c := rfl
  rw [hl] at h
  have := hθ c
  field_simp
  linarith

lemma doublet_x_a :
    (doublet lam θ hθ hab ψ hψ).x a * (θ a * θ b - ψ ^ 2) = θ b * lam a - ψ * lam b := by
  set F := doublet lam θ hθ hab ψ hψ
  have ha := F.D_x a
  have hb := F.D_x b
  have hrowa : ∀ j, F.D a j = (if a = j then θ a else 0) + (if j = b then ψ else 0) := by
    intro j
    simp only [F, doublet, doubletD, Matrix.of_apply]
    simp [hab, Ne.symm hab]
  have hrowb : ∀ j, F.D b j = (if b = j then θ b else 0) + (if j = a then ψ else 0) := by
    intro j
    simp only [F, doublet, doubletD, Matrix.of_apply]
    simp [hab, Ne.symm hab]
  simp only [hrowa, add_mul, ite_mul, zero_mul, sum_add_distrib, sum_ite_eq, sum_ite_eq',
    mem_univ, ite_true] at ha
  simp only [hrowb, add_mul, ite_mul, zero_mul, sum_add_distrib, sum_ite_eq, sum_ite_eq',
    mem_univ, ite_true] at hb
  have hla : F.lam a = lam a := rfl
  have hlb : F.lam b = lam b := rfl
  rw [hla] at ha
  rw [hlb] at hb
  linear_combination θ b * ha - ψ * hb

/-- **Theorem (local dependence flips edges).** In a one-factor model with positive loadings and a
single residual covariance `ψ` between items `a` and `b`, the edge between `a` and any other item
`c` is negative iff `θ_b λ_a < ψ λ_b`, and positive iff `ψ λ_b < θ_b λ_a`. -/
theorem doublet_edge_neg_iff (hlam : ∀ i, 0 < lam i) {c : ι} (hca : c ≠ a) (hcb : c ≠ b) :
    ((doublet lam θ hθ hab ψ hψ).pcor a c < 0 ↔ θ b * lam a < ψ * lam b) ∧
    (0 < (doublet lam θ hθ hab ψ hψ).pcor a c ↔ ψ * lam b < θ b * lam a) := by
  set F := doublet lam θ hθ hab ψ hψ
  have hsign := F.pcor_sign (doublet_Dinv_zero lam θ hθ hab ψ hψ hca hcb)
  have hxc : 0 < F.x c := by
    rw [doublet_x_other lam θ hθ hab ψ hψ hca hcb]; exact div_pos (hlam c) (hθ c)
  have hdet : 0 < θ a * θ b - ψ ^ 2 := by linarith
  have hxa := doublet_x_a lam θ hθ hab ψ hψ
  rw [hsign.1, hsign.2]
  constructor
  · constructor
    · intro h
      have : F.x a < 0 := by
        by_contra h'
        have := mul_nonneg (not_lt.mp h') hxc.le
        linarith
      nlinarith
    · intro h
      have : F.x a < 0 := by
        by_contra h'
        have := mul_nonneg (not_lt.mp h') hdet.le
        linarith
      exact mul_neg_of_neg_of_pos this hxc
  · constructor
    · intro h
      have : 0 < F.x a := by
        by_contra h'
        have := mul_nonpos_iff.2 (Or.inr ⟨not_lt.mp h', hxc.le⟩)
        linarith
      nlinarith
    · intro h
      have : 0 < F.x a := by
        by_contra h'
        have := mul_nonpos_iff.2 (Or.inr ⟨not_lt.mp h', hdet.le⟩)
        linarith
      exact mul_pos this hxc

/-- **Corollary.** In terms of the residual correlation `r = ψ/√(θ_a θ_b)`: if
`r > √(θ_b/θ_a) · λ_a/λ_b`, then every edge from `a` to an item outside the pair is negative. -/
theorem doublet_all_edges_neg (hlam : ∀ i, 0 < lam i) (hflip : θ b * lam a < ψ * lam b) :
    ∀ c, c ≠ a → c ≠ b → (doublet lam θ hθ hab ψ hψ).pcor a c < 0 :=
  fun _ hca hcb => (doublet_edge_neg_iff lam θ hθ hab ψ hψ hlam hca hcb).1.2 hflip

lemma doubletD_comm (θ : ι → ℝ) (a b : ι) (ψ : ℝ) : doubletD θ a b ψ = doubletD θ b a ψ := by
  ext i j
  simp only [doubletD, Matrix.of_apply]
  split_ifs <;> ring

/-- Both sides cannot flip at once: if `a`'s edges flip, then `ψ λ_a < θ_a λ_b`. -/
theorem doublet_no_double_flip {lam θ : ι → ℝ} {a b : ι} {ψ : ℝ} (hθ : ∀ i, 0 < θ i)
    (hlam : ∀ i, 0 < lam i) (hψ : ψ ^ 2 < θ a * θ b) (hflip : θ b * lam a < ψ * lam b) :
    ψ * lam a < θ a * lam b := by
  have ha := hθ a; have hb := hθ b; have hla := hlam a; have hlb := hlam b
  by_contra h
  push Not at h
  have hψpos : 0 < ψ := by
    by_contra h'
    push Not at h'
    nlinarith
  have h1 : θ b * lam a * (θ a * lam b) < ψ * lam b * (ψ * lam a) :=
    mul_lt_mul hflip h (by positivity) (by positivity)
  nlinarith

/-- **Corollary.** When `a`'s edges flip, the edges from `b` to items outside the pair stay
positive. -/
theorem doublet_b_edges_pos (hlam : ∀ i, 0 < lam i) (hflip : θ b * lam a < ψ * lam b) {c : ι}
    (hca : c ≠ a) (hcb : c ≠ b) : 0 < (doublet lam θ hθ hab ψ hψ).pcor b c := by
  have hψ' : ψ ^ 2 < θ b * θ a := by rw [mul_comm]; exact hψ
  have heq : doublet lam θ hθ hab ψ hψ = doublet lam θ hθ hab.symm ψ hψ' := by
    unfold doublet
    congr 1
    exact doubletD_comm θ a b ψ
  rw [heq]
  exact (doublet_edge_neg_iff lam θ hθ hab.symm ψ hψ' hlam hcb hca).2.2
    (doublet_no_double_flip hθ hlam hψ hflip)

/-- Data of the concrete case below: three items. -/
noncomputable def exLam : Fin 3 → ℝ := ![2/5, 4/5, 3/5]
noncomputable def exTheta : Fin 3 → ℝ := ![21/25, 9/25, 16/25]
def i0 : Fin 3 := 0
def i1 : Fin 3 := 1

lemma h01 : i0 ≠ i1 := by decide
lemma ex_hθ : ∀ i, 0 < exTheta i := by intro i; fin_cases i <;> norm_num [exTheta]
lemma ex_hlam : ∀ i, 0 < exLam i := by intro i; fin_cases i <;> norm_num [exLam]
lemma ex_hψ : (19 / 100 : ℝ) ^ 2 < exTheta i0 * exTheta i1 := by norm_num [exTheta, i0, i1]
lemma ex_flip : exTheta i1 * exLam i0 < 19 / 100 * exLam i1 := by norm_num [exTheta, exLam, i0, i1]

/-- One factor with standardized loadings `.4` (item `i0`), `.8` (item `i1`) and `.6` (item 2),
and a residual covariance `.19` between `i0` and `i1` (residual correlation about `.35`). -/
noncomputable def exModel : Model (Fin 3) := doublet exLam exTheta ex_hθ h01 (19 / 100) ex_hψ

/-- **Example.** In `exModel`, the edge from item `i0` to item 2 is negative, while the edge from
item `i1` to item 2 is positive. -/
theorem example_flip : exModel.pcor i0 2 < 0 ∧ 0 < exModel.pcor i1 2 :=
  ⟨doublet_all_edges_neg exLam exTheta ex_hθ h01 (19 / 100) ex_hψ ex_hlam ex_flip 2
      (by decide) (by decide),
    doublet_b_edges_pos exLam exTheta ex_hθ h01 (19 / 100) ex_hψ ex_hlam ex_flip
      (by decide) (by decide)⟩

end Doublet

end LocalDependence

#print axioms LocalDependence.Model.pcor_sign
#print axioms LocalDependence.doublet_edge_neg_iff
#print axioms LocalDependence.doublet_b_edges_pos
#print axioms LocalDependence.example_flip
