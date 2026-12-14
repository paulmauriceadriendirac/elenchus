import FactorNetworks

/-!
# Negative bridges between positively correlated factors

Simple-structure factor model; the network is the matrix of population partial correlations.
By `SSModel.pcor_eq`, the edge between an item of factor `b` and an item of factor `c` is
`N b c · wᵢ · wⱼ` with `w > 0`, where `N = (Φ⁻¹ + D)⁻¹`, `D = diag(S₁, …, S_K)` and
`S_b = ∑_{i ∈ b} λᵢ²/θᵢ`. So every edge between two clusters has the sign of one number, `N b c`.

* `Ncpl_row` (resolvent identity): changing the measurement of cluster `b` alone rescales row `b`
  of `N` by a positive factor.
* `bridge_sign_invariant`: the sign of the edges between clusters `b` and `c` does not depend on
  how clusters `b` and `c` are measured (how many items, which loadings, which unique variances).
  Only the factor covariance matrix and the measurement of the *other* clusters matter.
* `N01_formula`, `bridge01_sign` (three factors): `N₀₁ · det(ΦD + 1) = φ₀₁(1 + S₂φ₂₂) − S₂φ₀₂φ₁₂`
  with `det(ΦD + 1) > 0`. `bridge01_neg_iff`: with standardized factors, the edges between
  clusters 0 and 1 are negative iff `φ₀₁ < φ₀₂ φ₁₂ H₂`, where `H₂ = S₂/(1 + S₂)` is the maximal
  reliability (Hancock and Mueller's coefficient H) of cluster 2.
* `example_negative_bridge`: factor correlations `.2, .7, .7`, one item per factor with
  `λ = θ = 1`. Every covariance is positive (`example_cov_pos`), yet items 0 and 1 have a
  negative partial correlation.
-/

open Finset Matrix
open scoped Matrix

set_option linter.unusedSectionVars false
set_option linter.unusedSimpArgs false
set_option linter.deprecated false

namespace FactorNetworks

namespace SSModel

lemma sign_aux {x P : ℝ} (hP : 0 < P) : (x * P < 0 ↔ x < 0) ∧ (0 < x * P ↔ 0 < x) :=
  ⟨⟨fun h => by nlinarith, fun h => by nlinarith⟩, ⟨fun h => by nlinarith, fun h => by nlinarith⟩⟩

section General

variable {β : Type*} [Fintype β] [DecidableEq β]

/-- The block coupling `(Φ⁻¹ + diag s)⁻¹`. -/
noncomputable def Ncpl (Φ : Matrix β β ℝ) (s : β → ℝ) : Matrix β β ℝ := (Φ⁻¹ + diagonal s)⁻¹

lemma inner_pd' {Φ : Matrix β β ℝ} (hΦ : Φ.PosDef) {s : β → ℝ} (hs : ∀ b, 0 ≤ s b) :
    (Φ⁻¹ + diagonal s).PosDef :=
  hΦ.inv.add_posSemidef (posSemidef_diagonal_iff.2 hs)

lemma Ncpl_pd {Φ : Matrix β β ℝ} (hΦ : Φ.PosDef) {s : β → ℝ} (hs : ∀ b, 0 ≤ s b) :
    (Ncpl Φ s).PosDef := (inner_pd' hΦ hs).inv

lemma Ncpl_symm {Φ : Matrix β β ℝ} (hΦ : Φ.PosDef) {s : β → ℝ} (hs : ∀ b, 0 ≤ s b) (b c : β) :
    Ncpl Φ s b c = Ncpl Φ s c b := by
  have := (Ncpl_pd hΦ hs).isHermitian.apply c b
  simpa using this

/-- **Resolvent identity.** `N(s) = N(s') + N(s) · diag(s' − s) · N(s')`. -/
lemma Ncpl_resolvent {Φ : Matrix β β ℝ} (hΦ : Φ.PosDef) {s s' : β → ℝ}
    (hs : ∀ b, 0 ≤ s b) (hs' : ∀ b, 0 ≤ s' b) :
    Ncpl Φ s = Ncpl Φ s' + Ncpl Φ s * diagonal (s' - s) * Ncpl Φ s' := by
  have hM : IsUnit (Φ⁻¹ + diagonal s).det :=
    isUnit_iff_ne_zero.2 (inner_pd' hΦ hs).det_pos.ne'
  have hM' : IsUnit (Φ⁻¹ + diagonal s').det :=
    isUnit_iff_ne_zero.2 (inner_pd' hΦ hs').det_pos.ne'
  have h1 : (Φ⁻¹ + diagonal s)⁻¹ * (Φ⁻¹ + diagonal s) = 1 := nonsing_inv_mul _ hM
  have h2 : (Φ⁻¹ + diagonal s') * (Φ⁻¹ + diagonal s')⁻¹ = 1 := mul_nonsing_inv _ hM'
  have hdiff : Φ⁻¹ + diagonal s' = (Φ⁻¹ + diagonal s) + diagonal (s' - s) := by
    ext i j
    simp only [Matrix.add_apply, Matrix.diagonal_apply, Pi.sub_apply]
    split_ifs <;> ring
  unfold Ncpl
  calc (Φ⁻¹ + diagonal s)⁻¹
      = (Φ⁻¹ + diagonal s)⁻¹ * ((Φ⁻¹ + diagonal s') * (Φ⁻¹ + diagonal s')⁻¹) := by
        rw [h2, Matrix.mul_one]
    _ = (Φ⁻¹ + diagonal s)⁻¹ *
          (((Φ⁻¹ + diagonal s) + diagonal (s' - s)) * (Φ⁻¹ + diagonal s')⁻¹) := by
        rw [← hdiff]
    _ = ((Φ⁻¹ + diagonal s)⁻¹ * (Φ⁻¹ + diagonal s)) * (Φ⁻¹ + diagonal s')⁻¹
          + (Φ⁻¹ + diagonal s)⁻¹ * diagonal (s' - s) * (Φ⁻¹ + diagonal s')⁻¹ := by
        simp only [Matrix.add_mul, Matrix.mul_add, Matrix.mul_assoc]
    _ = (Φ⁻¹ + diagonal s')⁻¹
          + (Φ⁻¹ + diagonal s)⁻¹ * diagonal (s' - s) * (Φ⁻¹ + diagonal s')⁻¹ := by
        rw [h1, Matrix.one_mul]

variable {Φ : Matrix β β ℝ} (hΦ : Φ.PosDef) {s s' : β → ℝ}
  (hs : ∀ k, 0 ≤ s k) (hs' : ∀ k, 0 ≤ s' k)
include hΦ hs hs'

/-- Changing the measurement of cluster `b` alone rescales row `b` of the coupling. -/
lemma Ncpl_row {b : β} (hsb : ∀ k, k ≠ b → s k = s' k) (c : β) :
    Ncpl Φ s b c = Ncpl Φ s' b c * (1 + (s' b - s b) * Ncpl Φ s b b) := by
  have h := congrFun (congrFun (Ncpl_resolvent hΦ hs hs') b) c
  rw [Matrix.add_apply, Matrix.mul_apply] at h
  simp only [Matrix.mul_diagonal, Pi.sub_apply] at h
  rw [Finset.sum_eq_single b (fun k _ hk => by rw [hsb k hk, sub_self, mul_zero, zero_mul])
    (fun hb => absurd (mem_univ b) hb)] at h
  linear_combination h

lemma Ncpl_factor_pos {b : β} (hsb : ∀ k, k ≠ b → s k = s' k) :
    0 < 1 + (s' b - s b) * Ncpl Φ s b b := by
  have h := Ncpl_row hΦ hs hs' hsb b
  have h1 : 0 < Ncpl Φ s b b := (Ncpl_pd hΦ hs).diag_pos
  have h2 : 0 < Ncpl Φ s' b b := (Ncpl_pd hΦ hs').diag_pos
  nlinarith

lemma Ncpl_scale {b : β} (hsb : ∀ k, k ≠ b → s k = s' k) (c : β) :
    ∃ κ : ℝ, 0 < κ ∧ Ncpl Φ s' b c = κ * Ncpl Φ s b c := by
  have h := Ncpl_row hΦ hs hs' hsb c
  have hp := Ncpl_factor_pos hΦ hs hs' hsb
  refine ⟨1 / (1 + (s' b - s b) * Ncpl Φ s b b), by positivity, ?_⟩
  rw [h]
  field_simp

/-- **Two-cluster invariance.** If `s` and `s'` agree outside clusters `b` and `c`, then
`N(s') b c` is a positive multiple of `N(s) b c`. -/
lemma Ncpl_two {b c : β} (hsbc : ∀ k, k ≠ b → k ≠ c → s k = s' k) :
    ∃ κ : ℝ, 0 < κ ∧ Ncpl Φ s' b c = κ * Ncpl Φ s b c := by
  set u := Function.update s b (s' b) with hu
  have hu0 : ∀ k, 0 ≤ u k := by
    intro k
    by_cases hk : k = b
    · rw [hk]; simp [hu, hs']
    · simp [hu, Function.update_apply, hk, hs]
  have h1 : ∀ k, k ≠ b → s k = u k := by
    intro k hk; simp [hu, Function.update_apply, hk]
  have h2 : ∀ k, k ≠ c → u k = s' k := by
    intro k hk
    by_cases hkb : k = b
    · rw [hkb]; simp [hu]
    · simp only [hu, Function.update_apply, hkb, ite_false]
      exact hsbc k hkb hk
  obtain ⟨κ1, hκ1, e1⟩ := Ncpl_scale hΦ hs hu0 h1 c
  obtain ⟨κ2, hκ2, e2⟩ := Ncpl_scale hΦ hu0 hs' h2 b
  refine ⟨κ2 * κ1, mul_pos hκ2 hκ1, ?_⟩
  rw [Ncpl_symm hΦ hs' b c, e2, Ncpl_symm hΦ hu0 c b, e1]
  ring

end General

/-- **Theorem (bridge signs ignore the bridged clusters).** Take two simple-structure models with
the same factor covariance matrix whose clusters other than `b` and `c` have the same signal
sums `S_k`. They may differ arbitrarily in clusters `b` and `c`: number of items, loadings,
unique variances. Then every edge between clusters `b` and `c` has the same sign in both. -/
theorem bridge_sign_invariant {ι ι' β : Type*} [Fintype ι] [DecidableEq ι] [Fintype ι']
    [DecidableEq ι'] [Fintype β] [DecidableEq β] (F : SSModel ι β) (F' : SSModel ι' β)
    (hΦ : F.Phi = F'.Phi) {b c : β} (hS : ∀ k, k ≠ b → k ≠ c → F.Sb k = F'.Sb k)
    {i j : ι} (hij : i ≠ j) (hi : F.blk i = b) (hj : F.blk j = c)
    {i' j' : ι'} (hij' : i' ≠ j') (hi' : F'.blk i' = b) (hj' : F'.blk j' = c) :
    (F.pcor i j < 0 ↔ F'.pcor i' j' < 0) ∧ (0 < F.pcor i j ↔ 0 < F'.pcor i' j') := by
  have hN : F.N = Ncpl F.Phi F.Sb := rfl
  have hN' : F'.N = Ncpl F.Phi F'.Sb := by rw [hΦ]; rfl
  obtain ⟨κ, hκ, e⟩ := Ncpl_two F.Phi_pd F.Sb_nonneg F'.Sb_nonneg hS
  have e1 : F.pcor i j = Ncpl F.Phi F.Sb b c * (F.w i * F.w j) := by
    rw [F.pcor_eq hij, hi, hj, hN]; ring
  have e2 : F'.pcor i' j' = Ncpl F.Phi F.Sb b c * (κ * (F'.w i' * F'.w j')) := by
    rw [F'.pcor_eq hij', hi', hj', hN', e]; ring
  have P1 : 0 < F.w i * F.w j := mul_pos (F.w_pos i) (F.w_pos j)
  have P2 : 0 < κ * (F'.w i' * F'.w j') := mul_pos hκ (mul_pos (F'.w_pos i') (F'.w_pos j'))
  rw [e1, e2]
  exact ⟨(sign_aux P1).1.trans (sign_aux P2).1.symm, (sign_aux P1).2.trans (sign_aux P2).2.symm⟩

/-- The block signal sums with clusters `b` and `c` removed. -/
noncomputable def reducedSb {ι β : Type*} [Fintype ι] [DecidableEq ι] [Fintype β] [DecidableEq β]
    (F : SSModel ι β) (b c : β) : β → ℝ :=
  Function.update (Function.update F.Sb b 0) c 0

/-- **Theorem (the sign of a bridge, for any number of factors).** Every edge between clusters `b`
and `c` has the sign of the `(b, c)` entry of `(Φ⁻¹ + D')⁻¹`, where `D'` keeps the signal sums
of all *other* clusters and sets those of `b` and `c` to zero. That entry is the covariance of
factors `b` and `c` given the items of the other clusters. -/
theorem bridge_sign_reduced {ι β : Type*} [Fintype ι] [DecidableEq ι] [Fintype β]
    [DecidableEq β] (F : SSModel ι β) {b c : β} {i j : ι} (hij : i ≠ j) (hi : F.blk i = b)
    (hj : F.blk j = c) :
    (F.pcor i j < 0 ↔ Ncpl F.Phi (F.reducedSb b c) b c < 0) ∧
    (0 < F.pcor i j ↔ 0 < Ncpl F.Phi (F.reducedSb b c) b c) := by
  have hred0 : ∀ k, 0 ≤ F.reducedSb b c k := by
    intro k
    unfold reducedSb
    by_cases hkc : k = c
    · rw [hkc, Function.update_self]
    · rw [Function.update_of_ne hkc]
      by_cases hkb : k = b
      · rw [hkb, Function.update_self]
      · rw [Function.update_of_ne hkb]; exact F.Sb_nonneg k
  have hagree : ∀ k, k ≠ b → k ≠ c → F.reducedSb b c k = F.Sb k := by
    intro k hkb hkc
    unfold reducedSb
    rw [Function.update_of_ne hkc, Function.update_of_ne hkb]
  obtain ⟨κ, hκ, e⟩ := Ncpl_two F.Phi_pd hred0 F.Sb_nonneg hagree
  have hN : F.N = Ncpl F.Phi F.Sb := rfl
  have e1 : F.pcor i j = Ncpl F.Phi (F.reducedSb b c) b c * (κ * (F.w i * F.w j)) := by
    rw [F.pcor_eq hij, hi, hj, hN, e]; ring
  have hP : 0 < κ * (F.w i * F.w j) := mul_pos hκ (mul_pos (F.w_pos i) (F.w_pos j))
  rw [e1]
  exact sign_aux hP

section Three

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

lemma Phi_symm {β : Type*} [Fintype β] [DecidableEq β] (F : SSModel ι β) (x y : β) :
    F.Phi x y = F.Phi y x := by
  have := F.Phi_pd.isHermitian.apply y x
  simpa using this

/-- `det(ΦD + 1) > 0`. -/
lemma det_pos' {β : Type*} [Fintype β] [DecidableEq β] (F : SSModel ι β) :
    0 < (F.Phi * F.D + 1).det := by
  have h := congrArg Matrix.det F.N_eq
  rw [Matrix.det_mul] at h
  have hN := F.N_pd.det_pos
  have hΦ := F.Phi_pd.det_pos
  nlinarith

variable (F : SSModel ι (Fin 3))

/-- **Three factors: the exact bridge coefficient.**
`N₀₁ · det(ΦD + 1) = φ₀₁(1 + S₂φ₂₂) − S₂φ₀₂φ₁₂`. -/
theorem N01_formula : F.N 0 1 * (F.Phi * F.D + 1).det
    = F.Phi 0 1 * (1 + F.Sb 2 * F.Phi 2 2) - F.Sb 2 * F.Phi 0 2 * F.Phi 1 2 := by
  have e0 := F.N_eq_apply 0 1
  have e1 := F.N_eq_apply 1 1
  have e2 := F.N_eq_apply 2 1
  simp only [Fin.sum_univ_three] at e0 e1 e2
  have s10 := F.Phi_symm 1 0
  have s20 := F.Phi_symm 2 0
  have s21 := F.Phi_symm 2 1
  rw [Matrix.det_fin_three]
  simp only [D, Matrix.add_apply, Matrix.mul_diagonal, Matrix.one_apply_eq] at e0 e1 e2 ⊢
  simp only [Matrix.one_apply, Fin.isValue] at ⊢
  simp only [s10, s20, s21] at e0 e1 e2 ⊢
  norm_num
  linear_combination
    ((F.Sb 1)*(F.Sb 2)*(F.Phi 1 1)*(F.Phi 2 2) - (F.Sb 1)*(F.Sb 2)*(F.Phi 1 2)^2
      + (F.Sb 1)*(F.Phi 1 1) + (F.Sb 2)*(F.Phi 2 2) + 1) * e0
    + (-(F.Sb 1)*(F.Sb 2)*(F.Phi 2 2)*(F.Phi 0 1) + (F.Sb 1)*(F.Sb 2)*(F.Phi 0 2)*(F.Phi 1 2)
      - (F.Sb 1)*(F.Phi 0 1)) * e1
    + (-(F.Sb 1)*(F.Sb 2)*(F.Phi 1 1)*(F.Phi 0 2) + (F.Sb 1)*(F.Sb 2)*(F.Phi 0 1)*(F.Phi 1 2)
      - (F.Sb 2)*(F.Phi 0 2)) * e2

/-- **Theorem (three factors).** The edges between clusters 0 and 1 are negative iff
`φ₀₁(1 + S₂φ₂₂) < S₂φ₀₂φ₁₂`, and positive iff the reverse strict inequality holds. Nothing about
clusters 0 and 1 themselves enters. -/
theorem bridge01_sign {i j : ι} (hij : i ≠ j) (hi : F.blk i = 0) (hj : F.blk j = 1) :
    (F.pcor i j < 0 ↔ F.Phi 0 1 * (1 + F.Sb 2 * F.Phi 2 2) < F.Sb 2 * F.Phi 0 2 * F.Phi 1 2) ∧
    (0 < F.pcor i j ↔ F.Sb 2 * F.Phi 0 2 * F.Phi 1 2 < F.Phi 0 1 * (1 + F.Sb 2 * F.Phi 2 2)) := by
  have hΔ := F.det_pos'
  have hf := F.N01_formula
  have e : F.pcor i j = F.N 0 1 * (F.w i * F.w j) := by rw [F.pcor_eq hij, hi, hj]; ring
  have hP := mul_pos (F.w_pos i) (F.w_pos j)
  have k1 := (sign_aux (x := F.N 0 1) hP)
  have k2 := (sign_aux (x := F.N 0 1) hΔ)
  rw [hf, sub_neg, sub_pos] at k2
  rw [e]
  exact ⟨k1.1.trans k2.1.symm, k1.2.trans k2.2.symm⟩

/-- **Corollary (standardized factors).** With `φ₂₂ = 1`, the edges between clusters 0 and 1
are negative iff `φ₀₁ < φ₀₂ · φ₁₂ · H₂`, where `H₂ = S₂/(1 + S₂)` is the maximal reliability
(coefficient H) of cluster 2. -/
theorem bridge01_neg_iff {i j : ι} (hij : i ≠ j) (hi : F.blk i = 0) (hj : F.blk j = 1)
    (hstd : F.Phi 2 2 = 1) :
    F.pcor i j < 0 ↔ F.Phi 0 1 < F.Phi 0 2 * F.Phi 1 2 * (F.Sb 2 / (1 + F.Sb 2)) := by
  rw [(F.bridge01_sign hij hi hj).1, hstd]
  have hS := F.Sb_nonneg 2
  rw [mul_div_assoc', lt_div_iff₀ (by linarith)]
  constructor <;> intro h <;> linarith

end Three

/-! ## A concrete instance -/

/-- Factor correlations `φ₀₁ = .2`, `φ₀₂ = φ₁₂ = .7`. -/
noncomputable def Φex : Matrix (Fin 3) (Fin 3) ℝ := !![1, 1/5, 7/10; 1/5, 1, 7/10; 7/10, 7/10, 1]

lemma Φex_pd : Φex.PosDef := by
  rw [Matrix.posDef_iff_dotProduct_mulVec]
  refine ⟨?_, fun v hv => ?_⟩
  · ext i j; fin_cases i <;> fin_cases j <;> simp [Φex]
  · simp [Φex, Matrix.mulVec, dotProduct, Fin.sum_univ_three]
    by_cases h2 : v 2 = 0
    · by_cases h1 : v 1 = 0
      · have h0 : v 0 ≠ 0 := fun h0 => hv (by ext i; fin_cases i <;> simp [h0, h1, h2])
        rw [h1, h2]
        nlinarith [mul_self_pos.2 h0]
      · rw [h2]
        nlinarith [sq_nonneg (v 0 + v 1 / 5), mul_self_pos.2 h1]
    · nlinarith [sq_nonneg (v 0 + v 1 / 5 + 7 * v 2 / 10), sq_nonneg (v 1 + 7 * v 2 / 12),
        mul_self_pos.2 h2]

/-- One item per factor, all loadings and unique variances equal to 1. -/
noncomputable def exModel : SSModel (Fin 3) (Fin 3) where
  blk := id
  lam := fun _ => 1
  theta := fun _ => 1
  Phi := Φex
  lam_pos := fun _ => one_pos
  theta_pos := fun _ => one_pos
  Phi_pd := Φex_pd

lemma exModel_Sb (b : Fin 3) : exModel.Sb b = 1 := by
  simp [SSModel.Sb, exModel, SSModel.t]
  fin_cases b <;> decide

/-- Every covariance in the example is positive. -/
theorem example_cov_pos (i j : Fin 3) : 0 < exModel.Sigma i j := by
  fin_cases i <;> fin_cases j <;> simp [SSModel.Sigma, exModel, Φex]

/-- **Example.** Positive factor correlations and positive covariances everywhere, yet a negative
partial correlation between the items of factors 0 and 1. -/
theorem example_negative_bridge : exModel.pcor 0 1 < 0 := by
  rw [(exModel.bridge01_sign (i := 0) (j := 1) (by decide) rfl rfl).1, exModel_Sb]
  simp [exModel, Φex]
  norm_num

end SSModel

end FactorNetworks

#print axioms FactorNetworks.SSModel.bridge_sign_invariant
#print axioms FactorNetworks.SSModel.bridge_sign_reduced
#print axioms FactorNetworks.SSModel.N01_formula
#print axioms FactorNetworks.SSModel.bridge01_sign
#print axioms FactorNetworks.SSModel.bridge01_neg_iff
#print axioms FactorNetworks.SSModel.example_negative_bridge
#print axioms FactorNetworks.SSModel.example_cov_pos
