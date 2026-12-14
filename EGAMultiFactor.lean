import EGAModularity

/-!
# EGA with `K` equicorrelated factors: an exact population boundary

There are `K ≥ 2` factors, each measured by `n ≥ 2` parallel items (loading `λ`, unique
variance `θ`, `t = λ²/θ`), and every pair of factors correlates `0 ≤ φ < 1`. In the population
partial-correlation network:

* `ratio_eq`: every between-factor edge is `φ / (1 + n t (1 - φ)(1 + (K - 1)φ))` times every
  within-factor edge.
* `egaK_recover`: if `n φ < (n - 1)(1 + n t (1 - φ)(1 + (K - 1)φ))`, the factor partition is
  the unique maximizer of modularity.
* `egaK_fail`: if the inequality is reversed, a single community has strictly higher
  modularity than the factor partition.

The right-hand side grows with `K`, so adding factors makes them *easier* to recover.
-/

open Finset
open scoped Matrix
open EGA FactorNetworks

set_option linter.unusedSectionVars false
set_option linter.deprecated false
set_option linter.unusedSimpArgs false
set_option linter.unusedVariables false

namespace EGAK

variable {K : ℕ}

/-! ## Equicorrelation algebra: matrices `u I + v J` -/

/-- The matrix `u I + v J` on `Fin K`, where `J` is the all-ones matrix. -/
def M (u v : ℝ) : Matrix (Fin K) (Fin K) ℝ := Matrix.of fun i j => (if i = j then u else 0) + v

lemma M_mul (u₁ v₁ u₂ v₂ : ℝ) :
    (M u₁ v₁ : Matrix (Fin K) (Fin K) ℝ) * M u₂ v₂ = M (u₁ * u₂) (u₁ * v₂ + v₁ * u₂ + K * v₁ * v₂) := by
  ext i j
  simp only [M, Matrix.mul_apply, Matrix.of_apply]
  have h : ∀ k, ((if i = k then u₁ else 0) + v₁) * ((if k = j then u₂ else 0) + v₂)
      = (if i = k then u₁ * ((if k = j then u₂ else 0) + v₂) else 0)
        + (if k = j then v₁ * u₂ else 0) + v₁ * v₂ := by
    intro k; split_ifs <;> ring
  rw [sum_congr rfl fun k _ => h k, sum_add_distrib, sum_add_distrib, sum_ite_eq, sum_ite_eq']
  simp only [mem_univ, ite_true, sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul]
  split_ifs <;> ring

lemma M_one : (M 1 0 : Matrix (Fin K) (Fin K) ℝ) = 1 := by
  ext i j; simp [M, Matrix.one_apply]

lemma M_inv {u v u' v' : ℝ} (hu : u * u' = 1) (hv : u * v' + v * u' + K * v * v' = 0) :
    (M u v : Matrix (Fin K) (Fin K) ℝ)⁻¹ = M u' v' := by
  apply Matrix.inv_eq_right_inv
  rw [M_mul, hu, hv, M_one]

/-! ## `K` equal blocks: modularity -/

/-- `K` blocks of `n` nodes; within weight `a`, between weight `b`, no self-loops. -/
noncomputable def WK (a b : ℝ) (i j : Fin K × Fin n) : ℝ :=
  if i = j then 0 else if i.1 = j.1 then a else b

variable {n : ℕ}

lemma deg_WK (a b : ℝ) (i : Fin K × Fin n) :
    deg (WK a b) i = (n - 1) * a + (K - 1) * n * b := by
  have h : ∀ j, WK a b i j = b + (if i.1 = j.1 then a - b else 0) - (if i = j then a else 0) := by
    intro j
    unfold WK
    by_cases hij : i = j
    · subst hij; simp
    · by_cases hb : i.1 = j.1 <;> simp [hij, hb]
  unfold deg
  rw [sum_congr rfl (fun j _ => h j), sum_sub_distrib, sum_add_distrib, sum_ite_eq]
  simp only [mem_univ, ite_true, sum_const, card_univ, Fintype.card_prod, Fintype.card_fin,
    nsmul_eq_mul]
  have hblk : ∑ j : Fin K × Fin n, (if i.1 = j.1 then a - b else 0) = n * (a - b) := by
    rw [Fintype.sum_prod_type]
    have hinner : ∀ x : Fin K, ∑ _k : Fin n, (if i.1 = x then a - b else 0)
        = n * (if i.1 = x then a - b else 0) := fun x => by simp; split_ifs <;> ring
    simp only [hinner, ← mul_sum, sum_ite_eq, mem_univ, ite_true]
  rw [hblk]
  push_cast; ring

lemma total_WK (a b : ℝ) :
    total (WK (K := K) (n := n) a b) = K * n * ((n - 1) * a + (K - 1) * n * b) := by
  unfold total
  simp only [deg_WK, sum_const, card_univ, Fintype.card_prod, Fintype.card_fin, nsmul_eq_mul]
  push_cast; ring

lemma B_WK (a b : ℝ) (hd : 0 < (n - 1) * a + (K - 1) * n * b) (hK : 0 < K) (hn : 0 < n)
    (i j : Fin K × Fin n) :
    B (WK a b) i j = WK a b i j - ((n - 1) * a + (K - 1) * n * b) / (K * n) := by
  unfold B
  rw [deg_WK, deg_WK, total_WK]
  have : (0 : ℝ) < K := by exact_mod_cast hK
  have : (0 : ℝ) < n := by exact_mod_cast hn
  field_simp

theorem K_block_recover (a b : ℝ) (hK : 2 ≤ K) (hn : 2 ≤ n) (ha : 0 < a) (hb : 0 ≤ b)
    (h : n * b < (n - 1) * a) {γ : Type*} [DecidableEq γ] (c : Fin K × Fin n → γ) :
    modQ (WK (K := K) (n := n) a b) c ≤ modQ (WK (K := K) (n := n) a b) Prod.fst ∧
      ((∃ i j, (c i = c j) ≠ (i.1 = j.1)) →
        modQ (WK (K := K) (n := n) a b) c < modQ (WK (K := K) (n := n) a b) Prod.fst) := by
  have hK' : (2 : ℝ) ≤ K := by exact_mod_cast hK
  have hn' : (2 : ℝ) ≤ n := by exact_mod_cast hn
  have hd : 0 < (n - 1) * a + (K - 1) * n * b := by
    have : 0 ≤ (K - 1) * n * b := by
      have : (0 : ℝ) ≤ K - 1 := by linarith
      positivity
    nlinarith
  have hK0 : 0 < K := by omega
  have hn0 : 0 < n := by omega
  have hKn : (0 : ℝ) < K * n := by positivity
  have hin : ∀ i j : Fin K × Fin n, i ≠ j → i.1 = j.1 → 0 < B (WK a b) i j := by
    intro i j hij hb'
    rw [B_WK a b hd hK0 hn0]
    simp only [WK, hij, hb', ite_false, ite_true]
    rw [sub_pos, div_lt_iff₀ hKn]
    nlinarith
  have hout : ∀ i j : Fin K × Fin n, i.1 ≠ j.1 → B (WK a b) i j < 0 := by
    intro i j hb'
    have hij : i ≠ j := fun h => hb' (by rw [h])
    rw [B_WK a b hd hK0 hn0]
    simp only [WK, hij, hb', ite_false]
    rw [sub_neg, lt_div_iff₀ hKn]
    nlinarith
  exact ⟨modQ_le _ Prod.fst hin hout c, modQ_lt _ Prod.fst hin hout c⟩

theorem K_block_fail (a b : ℝ) (hK : 2 ≤ K) (hn : 2 ≤ n) (ha : 0 < a) (hb : 0 ≤ b)
    (h : (n - 1) * a < n * b) :
    modQ (WK (K := K) (n := n) a b) Prod.fst <
      modQ (WK (K := K) (n := n) a b) (fun _ : Fin K × Fin n => ()) := by
  have hK' : (2 : ℝ) ≤ K := by exact_mod_cast hK
  have hn' : (2 : ℝ) ≤ n := by exact_mod_cast hn
  have hd : 0 < (n - 1) * a + (K - 1) * n * b := by
    have : 0 ≤ (K - 1) * n * b := by
      have : (0 : ℝ) ≤ K - 1 := by linarith
      positivity
    nlinarith
  have hK0 : 0 < K := by omega
  have hn0 : 0 < n := by omega
  have hKn : (0 : ℝ) < K * n := by positivity
  have hcross : ∀ i j : Fin K × Fin n, i.1 ≠ j.1 → 0 < B (WK a b) i j := by
    intro i j hb'
    have hij : i ≠ j := fun h => hb' (by rw [h])
    rw [B_WK a b hd hK0 hn0]
    simp only [WK, hij, hb', ite_false]
    rw [sub_pos, div_lt_iff₀ hKn]
    nlinarith
  have term_le : ∀ i j : Fin K × Fin n, (if i.1 = j.1 then B (WK a b) i j else 0) ≤
      (if (fun _ : Fin K × Fin n => ()) i = (fun _ : Fin K × Fin n => ()) j
        then B (WK a b) i j else 0) := by
    intro i j
    by_cases hb' : i.1 = j.1
    · simp [hb']
    · simp only [hb', ite_false, ite_true]; exact (hcross i j hb').le
  unfold modQ
  have i0 : Fin n := ⟨0, by omega⟩
  let k0 : Fin K := ⟨0, by omega⟩
  let k1 : Fin K := ⟨1, by omega⟩
  have h01 : ((k0, i0) : Fin K × Fin n).1 ≠ ((k1, i0) : Fin K × Fin n).1 := by
    simp [k0, k1, Fin.ext_iff]
  apply sum_lt_sum (fun i _ => sum_le_sum fun j _ => term_le i j)
  refine ⟨(k0, i0), mem_univ _, sum_lt_sum (fun j _ => term_le _ j) ⟨(k1, i0), mem_univ _, ?_⟩⟩
  simp only [h01, ite_false, ite_true]
  exact hcross _ _ h01

/-! ## `K` equicorrelated parallel factors -/

/-- Factor correlation matrix with all correlations `φ`: `(1 - φ) I + φ J`. -/
def PhiK (φ : ℝ) : Matrix (Fin K) (Fin K) ℝ := M (1 - φ) φ

lemma PhiK_pd {φ : ℝ} (h0 : 0 ≤ φ) (h1 : φ < 1) : (PhiK (K := K) φ).PosDef := by
  rw [Matrix.posDef_iff_dotProduct_mulVec]
  refine ⟨?_, fun x hx => ?_⟩
  · ext i j
    simp only [PhiK, M, Matrix.conjTranspose_apply, Matrix.of_apply, star_trivial]
    by_cases h : i = j
    · subst h; rfl
    · simp [h, Ne.symm h]
  · have hmv : ∀ i, (PhiK (K := K) φ *ᵥ x) i = (1 - φ) * x i + φ * ∑ j, x j := by
      intro i
      simp only [PhiK, M, Matrix.mulVec, dotProduct, Matrix.of_apply, add_mul, ite_mul,
        zero_mul, sum_add_distrib, sum_ite_eq, mem_univ, ite_true, ← mul_sum]
    have e1 : ∑ i, x i * ((1 - φ) * x i) = (1 - φ) * ∑ i, x i ^ 2 := by
      rw [mul_sum]; exact sum_congr rfl fun i _ => by ring
    have e2 : ∑ i, x i * (φ * ∑ j, x j) = φ * (∑ i, x i) ^ 2 := by
      rw [← sum_mul]; ring
    have hq : star x ⬝ᵥ (PhiK φ *ᵥ x) = (1 - φ) * ∑ i, x i ^ 2 + φ * (∑ i, x i) ^ 2 := by
      rw [← e1, ← e2, ← sum_add_distrib]
      simp only [dotProduct, hmv, Pi.star_apply, star_trivial, mul_add]
    rw [hq]
    obtain ⟨i, hi⟩ : ∃ i, x i ≠ 0 := by
      by_contra h; push Not at h; exact hx (funext h)
    have hsum : 0 < ∑ i, x i ^ 2 :=
      sum_pos' (fun j _ => sq_nonneg _) ⟨i, mem_univ _, pow_pos (abs_pos.2 hi) 2 |>.trans_eq (sq_abs _)⟩
    have : 0 < (1 - φ) * ∑ i, x i ^ 2 := mul_pos (by linarith) hsum
    have : 0 ≤ φ * (∑ i, x i) ^ 2 := by positivity
    linarith

lemma M_add (u₁ v₁ u₂ v₂ : ℝ) :
    (M u₁ v₁ : Matrix (Fin K) (Fin K) ℝ) + M u₂ v₂ = M (u₁ + u₂) (v₁ + v₂) := by
  ext i j; simp only [M, Matrix.add_apply, Matrix.of_apply]; split_ifs <;> ring

lemma M_apply (u v : ℝ) (i j : Fin K) :
    (M u v : Matrix (Fin K) (Fin K) ℝ) i j = if i = j then u + v else v := by
  simp only [M, Matrix.of_apply]; split_ifs <;> ring

variable (n K) {l θ φ : ℝ} (hl : 0 < l) (hθ : 0 < θ) (h0 : 0 ≤ φ) (h1 : φ < 1)

/-- `K` equicorrelated factors, each with `n` parallel items. -/
noncomputable def parK : SSModel (Fin K × Fin n) (Fin K) where
  blk := Prod.fst
  lam := fun _ => l
  theta := fun _ => θ
  Phi := PhiK φ
  lam_pos := fun _ => hl
  theta_pos := fun _ => hθ
  Phi_pd := PhiK_pd h0 h1

lemma parK_Sb (b : Fin K) : (parK K n hl hθ h0 h1).Sb b = n * (l ^ 2 / θ) := by
  have hf : (univ.filter fun i : Fin K × Fin n => i.1 = b)
      = ({b} : Finset (Fin K)) ×ˢ (univ : Finset (Fin n)) := by
    ext ⟨x, k⟩; simp [eq_comm]
  show ∑ i ∈ univ.filter (fun i : Fin K × Fin n => i.1 = b), (l ^ 2 / θ) = _
  rw [hf, sum_const, card_product, card_singleton, card_univ, Fintype.card_fin]
  simp

/-- Diagonal of `Φ⁻¹ + D`. -/
noncomputable def xK (n : ℕ) (l θ φ : ℝ) : ℝ := 1 / (1 - φ) + n * (l ^ 2 / θ)
/-- Minus the off-diagonal of `Φ⁻¹ + D`. -/
noncomputable def yK (K : ℕ) (φ : ℝ) : ℝ := φ / ((1 - φ) * (1 + (K - 1) * φ))
noncomputable def zK (n K : ℕ) (l θ φ : ℝ) : ℝ := yK K φ / (xK n l θ φ - K * yK K φ)

variable {n K}

include hl hθ h0 h1 in
lemma key_pos (hK : 1 ≤ K) :
    0 < 1 - φ ∧ 0 < 1 + (K - 1) * φ ∧ 0 < xK n l θ φ ∧
      xK n l θ φ - K * yK K φ = 1 / (1 + (K - 1) * φ) + n * (l ^ 2 / θ) ∧
      0 < xK n l θ φ - K * yK K φ := by
  have hK' : (1 : ℝ) ≤ K := by exact_mod_cast hK
  have ha : 0 < 1 - φ := by linarith
  have hb : 0 < 1 + (K - 1) * φ := by nlinarith
  have ht : 0 ≤ n * (l ^ 2 / θ) := by positivity
  have hx : 0 < xK n l θ φ := by unfold xK; positivity
  have he : xK n l θ φ - K * yK K φ = 1 / (1 + (K - 1) * φ) + n * (l ^ 2 / θ) := by
    unfold xK yK; field_simp; ring
  refine ⟨ha, hb, hx, he, ?_⟩
  rw [he]; positivity

include hl hθ h0 h1 in
lemma parK_N (hK : 1 ≤ K) :
    (parK K n hl hθ h0 h1).N = M (1 / xK n l θ φ) (zK n K l θ φ / xK n l θ φ) := by
  obtain ⟨ha, hb, hx, he, hd⟩ := key_pos hl hθ h0 h1 (n := n) hK
  have hPinv : (PhiK (K := K) φ)⁻¹ = M (1 / (1 - φ)) (-yK K φ) := by
    unfold PhiK
    have ha' : (1 : ℝ) - φ ≠ 0 := ha.ne'
    have hb' : (1 : ℝ) + (K - 1) * φ ≠ 0 := hb.ne'
    have hb'' : (1 : ℝ) - φ + φ * K ≠ 0 := by
      have : (1 : ℝ) - φ + φ * K = 1 + (K - 1) * φ := by ring
      rw [this]; exact hb'
    have hb3 : (1 : ℝ) + φ * (K - 1) ≠ 0 := by
      have : (1 : ℝ) + φ * (K - 1) = 1 + (K - 1) * φ := by ring
      rw [this]; exact hb'
    have hy : (1 - φ) * yK K φ * (1 + (K - 1) * φ) = φ := by
      unfold yK; field_simp
    have hinv : (1 - φ) * (1 / (1 - φ)) = 1 := by field_simp
    apply M_inv
    · exact hinv
    · linear_combination (-(1 / (1 - φ))) * hy + (yK K φ * (1 + (K - 1) * φ)) * hinv
  have hD : (parK K n hl hθ h0 h1).D = M (n * (l ^ 2 / θ)) 0 := by
    ext i j
    simp only [SSModel.D, Matrix.diagonal_apply, parK_Sb, M_apply, add_zero]
  unfold SSModel.N
  rw [show (parK K n hl hθ h0 h1).Phi = PhiK φ from rfl, hPinv, hD, M_add, add_zero,
    show 1 / (1 - φ) + n * (l ^ 2 / θ) = xK n l θ φ from rfl]
  have hd' : xK n l θ φ - K * yK K φ ≠ 0 := hd.ne'
  have hz : zK n K l θ φ * (xK n l θ φ - K * yK K φ) = yK K φ := by
    unfold zK; exact div_mul_cancel₀ _ hd'
  apply M_inv
  · field_simp
  · linear_combination (1 / xK n l θ φ) * hz

include hl hθ h0 h1 in
lemma parK_N_apply (hK : 1 ≤ K) (b c : Fin K) :
    (parK K n hl hθ h0 h1).N b c =
      if b = c then (1 + zK n K l θ φ) / xK n l θ φ else zK n K l θ φ / xK n l θ φ := by
  rw [parK_N hl hθ h0 h1 hK, M_apply]
  split_ifs <;> ring

lemma parK_w (hK : 1 ≤ K) (i j : Fin K × Fin n) :
    (parK K n hl hθ h0 h1).w i = (parK K n hl hθ h0 h1).w j := by
  unfold SSModel.w SSModel.K SSModel.a
  simp only [Matrix.of_apply, ite_true, parK_N_apply hl hθ h0 h1 hK]
  rfl

/-- The population partial-correlation network: edge weights `|ρᵢⱼ|`. -/
noncomputable def WnetK : Fin K × Fin n → Fin K × Fin n → ℝ :=
  fun i j => if i = j then 0 else |(parK K n hl hθ h0 h1).pcor i j|

include hl hθ h0 h1 in
lemma zK_nonneg (hK : 1 ≤ K) : 0 ≤ zK n K l θ φ := by
  obtain ⟨ha, hb, hx, he, hd⟩ := key_pos hl hθ h0 h1 (n := n) hK
  unfold zK
  exact div_nonneg (by unfold yK; exact div_nonneg h0 (mul_pos ha hb).le) hd.le

lemma WnetK_eq (hK : 1 ≤ K) (hn : 0 < n) :
    WnetK (K := K) (n := n) hl hθ h0 h1 = WK (K := K) (n := n)
      ((1 + zK n K l θ φ) / xK n l θ φ * (parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn⟩) ^ 2)
      (zK n K l θ φ / xK n l θ φ * (parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn⟩) ^ 2) := by
  obtain ⟨ha, hb, hx, he, hd⟩ := key_pos hl hθ h0 h1 (n := n) hK
  have hz := zK_nonneg hl hθ h0 h1 (n := n) hK
  funext i j
  unfold WnetK WK
  by_cases hij : i = j
  · simp [hij]
  rw [if_neg hij, if_neg hij, (parK K n hl hθ h0 h1).pcor_eq hij, parK_N_apply hl hθ h0 h1 hK,
    parK_w hl hθ h0 h1 hK i (⟨0, by omega⟩, ⟨0, hn⟩), parK_w hl hθ h0 h1 hK j (⟨0, by omega⟩, ⟨0, hn⟩)]
  show |(if i.1 = j.1 then _ else _) * _ * _| = if i.1 = j.1 then _ else _
  have hw := (parK K n hl hθ h0 h1).w_pos (⟨0, by omega⟩, ⟨0, hn⟩)
  split_ifs
  · rw [abs_of_nonneg (mul_nonneg (mul_nonneg (div_nonneg (by linarith) hx.le) hw.le) hw.le)]
    ring
  · rw [abs_of_nonneg (mul_nonneg (mul_nonneg (div_nonneg hz hx.le) hw.le) hw.le)]
    ring

include hl hθ h0 h1 in
/-- The key relation `zK (1 - φ + n t (1 - φ)(1 + (K - 1)φ)) = φ`. -/
lemma zK_cross (hK : 1 ≤ K) :
    zK n K l θ φ * (1 - φ + n * (l ^ 2 / θ) * ((1 - φ) * (1 + (K - 1) * φ))) = φ := by
  obtain ⟨ha, hb, hx, he, hd⟩ := key_pos hl hθ h0 h1 (n := n) hK
  have hd' : xK n l θ φ - K * yK K φ ≠ 0 := hd.ne'
  have hz : zK n K l θ φ * (1 / (1 + (K - 1) * φ) + n * (l ^ 2 / θ)) = yK K φ := by
    rw [← he]; unfold zK; exact div_mul_cancel₀ _ hd'
  have hy : yK K φ * ((1 - φ) * (1 + (K - 1) * φ)) = φ := by
    have : (1 - φ) * (1 + (K - 1) * φ) ≠ 0 := (mul_pos ha hb).ne'
    have hb3 : (1 : ℝ) + φ * (K - 1) ≠ 0 := by
      have : (1 : ℝ) + φ * (K - 1) = 1 + (K - 1) * φ := by ring
      rw [this]; exact hb.ne'
    have ha3 : (1 : ℝ) - φ ≠ 0 := ha.ne'
    unfold yK; field_simp
  have hinvP : (1 + (K - 1) * φ) * (1 / (1 + (K - 1) * φ)) = 1 := by
    have := hb.ne'; field_simp
  linear_combination ((1 - φ) * (1 + (K - 1) * φ)) * hz + hy
    + (-(zK n K l θ φ * (1 - φ))) * hinvP

include hl hθ h0 h1 in
/-- **Between/within edge ratio**, in closed form. -/
theorem ratio_eq (hK : 1 ≤ K) :
    (zK n K l θ φ / xK n l θ φ) / ((1 + zK n K l θ φ) / xK n l θ φ)
      = φ / (1 + n * (l ^ 2 / θ) * (1 - φ) * (1 + (K - 1) * φ)) := by
  obtain ⟨ha, hb, hx, he, hd⟩ := key_pos hl hθ h0 h1 (n := n) hK
  have hz := zK_nonneg hl hθ h0 h1 (n := n) hK
  have hpos : 0 < 1 + n * (l ^ 2 / θ) * (1 - φ) * (1 + (K - 1) * φ) := by
    have : 0 ≤ n * (l ^ 2 / θ) * (1 - φ) * (1 + (K - 1) * φ) :=
      mul_nonneg (mul_nonneg (by positivity) ha.le) hb.le
    linarith
  have hd' : xK n l θ φ - K * yK K φ ≠ 0 := hd.ne'
  have hc := zK_cross hl hθ h0 h1 (n := n) hK
  have h1z : 0 < 1 + zK n K l θ φ := by linarith
  rw [div_div_div_cancel_right₀ hx.ne', div_eq_div_iff h1z.ne' hpos.ne']
  linear_combination hc

include hl hθ h0 h1 in
lemma condK (hK : 1 ≤ K) :
    (n - 1) * (1 + zK n K l θ φ) - n * zK n K l θ φ
      = ((n - 1) * (1 + n * (l ^ 2 / θ) * (1 - φ) * (1 + (K - 1) * φ)) - n * φ)
        / (1 - φ + n * (l ^ 2 / θ) * ((1 - φ) * (1 + (K - 1) * φ))) := by
  obtain ⟨ha, hb, hx, he, hd⟩ := key_pos hl hθ h0 h1 (n := n) hK
  have hc := zK_cross hl hθ h0 h1 (n := n) hK
  have hden : 0 < 1 - φ + n * (l ^ 2 / θ) * ((1 - φ) * (1 + (K - 1) * φ)) := by
    have : 0 ≤ n * (l ^ 2 / θ) * ((1 - φ) * (1 + (K - 1) * φ)) :=
      mul_nonneg (by positivity) (mul_pos ha hb).le
    linarith
  rw [eq_div_iff hden.ne']
  linear_combination (-1 : ℝ) * hc

/-- **Theorem (EGA recovers `K` equicorrelated factors).** If
`n φ < (n - 1)(1 + n t (1 - φ)(1 + (K - 1)φ))`, with `t = λ²/θ`, the factor partition is the
unique maximizer of modularity of the population partial-correlation network. -/
theorem egaK_recover (hK : 2 ≤ K) (hn : 2 ≤ n)
    (h : n * φ < (n - 1) * (1 + n * (l ^ 2 / θ) * (1 - φ) * (1 + (K - 1) * φ)))
    {γ : Type*} [DecidableEq γ] (c : Fin K × Fin n → γ) :
    modQ (WnetK (K := K) (n := n) hl hθ h0 h1) c ≤ modQ (WnetK (K := K) (n := n) hl hθ h0 h1) Prod.fst ∧
      ((∃ i j, (c i = c j) ≠ (i.1 = j.1)) →
        modQ (WnetK (K := K) (n := n) hl hθ h0 h1) c < modQ (WnetK (K := K) (n := n) hl hθ h0 h1) Prod.fst) := by
  have hK1 : 1 ≤ K := by omega
  have hn0 : 0 < n := by omega
  obtain ⟨ha, hb, hx, he, hd⟩ := key_pos hl hθ h0 h1 (n := n) hK1
  have hz := zK_nonneg hl hθ h0 h1 (n := n) hK1
  have hw := (parK K n hl hθ h0 h1).w_pos (⟨0, by omega⟩, ⟨0, hn0⟩)
  rw [WnetK_eq hl hθ h0 h1 hK1 hn0]
  have hden : 0 < 1 - φ + n * (l ^ 2 / θ) * ((1 - φ) * (1 + (K - 1) * φ)) := by
    have : 0 ≤ n * (l ^ 2 / θ) * ((1 - φ) * (1 + (K - 1) * φ)) :=
      mul_nonneg (by positivity) (mul_pos ha hb).le
    linarith
  have hc : n * zK n K l θ φ < (n - 1) * (1 + zK n K l θ φ) := by
    have := condK hl hθ h0 h1 (n := n) hK1
    have : 0 < (n - 1) * (1 + zK n K l θ φ) - n * zK n K l θ φ := by
      rw [this]; exact div_pos (by linarith) hden
    linarith
  refine K_block_recover _ _ hK hn (by positivity) (by positivity) ?_ c
  have hpos : 0 < (parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn0⟩) ^ 2 / xK n l θ φ := by
    positivity
  have := mul_lt_mul_of_pos_right hc hpos
  calc (n : ℝ) * (zK n K l θ φ / xK n l θ φ * (parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn0⟩) ^ 2)
      = n * zK n K l θ φ * ((parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn0⟩) ^ 2 / xK n l θ φ) := by
        ring
    _ < (n - 1) * (1 + zK n K l θ φ) *
          ((parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn0⟩) ^ 2 / xK n l θ φ) := this
    _ = (n - 1) * ((1 + zK n K l θ φ) / xK n l θ φ *
          (parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn0⟩) ^ 2) := by ring

/-- **Theorem (EGA fails).** If the inequality is reversed, one community for everything has
strictly higher modularity than the true factor partition, even with infinite data. -/
theorem egaK_fail (hK : 2 ≤ K) (hn : 2 ≤ n)
    (h : (n - 1) * (1 + n * (l ^ 2 / θ) * (1 - φ) * (1 + (K - 1) * φ)) < n * φ) :
    modQ (WnetK (K := K) (n := n) hl hθ h0 h1) Prod.fst <
      modQ (WnetK (K := K) (n := n) hl hθ h0 h1) (fun _ : Fin K × Fin n => ()) := by
  have hK1 : 1 ≤ K := by omega
  have hn0 : 0 < n := by omega
  obtain ⟨ha, hb, hx, he, hd⟩ := key_pos hl hθ h0 h1 (n := n) hK1
  have hz := zK_nonneg hl hθ h0 h1 (n := n) hK1
  have hw := (parK K n hl hθ h0 h1).w_pos (⟨0, by omega⟩, ⟨0, hn0⟩)
  rw [WnetK_eq hl hθ h0 h1 hK1 hn0]
  have hden : 0 < 1 - φ + n * (l ^ 2 / θ) * ((1 - φ) * (1 + (K - 1) * φ)) := by
    have : 0 ≤ n * (l ^ 2 / θ) * ((1 - φ) * (1 + (K - 1) * φ)) :=
      mul_nonneg (by positivity) (mul_pos ha hb).le
    linarith
  have hc : (n - 1) * (1 + zK n K l θ φ) < n * zK n K l θ φ := by
    have := condK hl hθ h0 h1 (n := n) hK1
    have : (n - 1) * (1 + zK n K l θ φ) - n * zK n K l θ φ < 0 := by
      rw [this]; exact div_neg_of_neg_of_pos (by linarith) hden
    linarith
  refine K_block_fail _ _ hK hn (by positivity) (by positivity) ?_
  have hpos : 0 < (parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn0⟩) ^ 2 / xK n l θ φ := by
    positivity
  have := mul_lt_mul_of_pos_right hc hpos
  calc ((n : ℝ) - 1) * ((1 + zK n K l θ φ) / xK n l θ φ *
          (parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn0⟩) ^ 2)
      = (n - 1) * (1 + zK n K l θ φ) *
          ((parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn0⟩) ^ 2 / xK n l θ φ) := by ring
    _ < n * zK n K l θ φ * ((parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn0⟩) ^ 2 / xK n l θ φ) :=
        this
    _ = n * (zK n K l θ φ / xK n l θ φ * (parK K n hl hθ h0 h1).w (⟨0, by omega⟩, ⟨0, hn0⟩) ^ 2) := by
        ring

end EGAK

#print axioms EGAK.egaK_recover
#print axioms EGAK.egaK_fail
#print axioms EGAK.ratio_eq
