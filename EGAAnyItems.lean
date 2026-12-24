import EGALongScale

/-!
# Long scales merge other scales: arbitrary loadings

`EGALongScale` assumes parallel items within each factor. This file removes that assumption: every
item has its own loading and unique variance.

* `merge_gain_any` (any symmetric weighted graph, any partition): merging blocks `b` and `c` changes
  modularity (times `2m`) by twice the sum of the modularity-matrix entries between them.
* `long_scale_merges_any`: any number of factors, any positive-definite factor covariance `Φ`, any
  loadings and unique variances. Add items to factor `m` whose signals `λ²/θ` stay between two
  positive constants. If factors `k` and `c` are still correlated given factor `m` and the items of
  the other factors, then once factor `m` is long enough, merging `k` and `c` scores strictly higher
  than the true partition.
* `three_factors_any`: with three factors the condition is `φ₀₁ φ₂₂ ≠ φ₀₂ φ₂₁`.
-/

open Finset

set_option linter.unusedSectionVars false
set_option linter.deprecated false
set_option linter.unusedSimpArgs false
set_option linter.unusedVariables false

namespace EGAM

open EGA FactorNetworks

/-! ## Any graph, any partition -/

section AnyGraph

variable {ι β : Type*} [Fintype ι] [DecidableEq ι] [Fintype β] [DecidableEq β]

/-- **Gain from a merge, in any symmetric weighted graph.** -/
theorem merge_gain_any (W : ι → ι → ℝ) (hW : ∀ i j, W i j = W j i) (blk : ι → β) {b c : β}
    (hbc : b ≠ c) : modQ W (merge blk b c) - modQ W blk =
      2 * ∑ i ∈ univ.filter (fun i => blk i = b), ∑ j ∈ univ.filter (fun j => blk j = c), B W i j := by
  have hB : ∀ i j, B W i j = B W j i := by
    intro i j; unfold B; rw [hW i j]; ring
  have hterm : ∀ i j, (if merge blk b c i = merge blk b c j then B W i j else 0) -
      (if blk i = blk j then B W i j else 0) =
      (if blk i = b then (if blk j = c then B W i j else 0) else 0) +
      (if blk j = b then (if blk i = c then B W j i else 0) else 0) := by
    intro i j
    rw [hB j i]
    simp only [merge]
    by_cases hib : blk i = b <;> by_cases hic : blk i = c <;> by_cases hjb : blk j = b <;>
      by_cases hjc : blk j = c <;> simp_all [eq_comm]
  have h1 : ∑ i, ∑ j, (if blk i = b then (if blk j = c then B W i j else 0) else 0) =
      ∑ i ∈ univ.filter (fun i => blk i = b), ∑ j ∈ univ.filter (fun j => blk j = c), B W i j := by
    rw [sum_filter]
    refine sum_congr rfl fun i _ => ?_
    split_ifs
    · rw [sum_filter]
    · simp
  have h2 : ∑ i, ∑ j, (if blk j = b then (if blk i = c then B W j i else 0) else 0) =
      ∑ i ∈ univ.filter (fun i => blk i = b), ∑ j ∈ univ.filter (fun j => blk j = c), B W i j := by
    rw [sum_comm]; exact h1
  unfold modQ
  rw [← sum_sub_distrib, sum_congr rfl fun i _ => by rw [← sum_sub_distrib,
    sum_congr rfl fun j _ => hterm i j, sum_add_distrib], sum_add_distrib, h1, h2]
  ring

end AnyGraph

/-! ## Any simple-structure factor model -/

section AnyModel

variable {ι β : Type} [Fintype ι] [DecidableEq ι] [Fintype β] [DecidableEq β] (F : SSModel ι β)

/-- The population partial-correlation network: edge weights `|ρᵢⱼ|`, no self-loops. -/
noncomputable def netF (i j : ι) : ℝ := if i = j then 0 else |F.pcor i j|

/-- Total node factor of block `b`. -/
noncomputable def VF (b : β) : ℝ := ∑ i ∈ univ.filter (fun i => F.blk i = b), F.w i

lemma netF_eq {i j : ι} (hij : i ≠ j) :
    netF F i j = |F.N (F.blk i) (F.blk j)| * F.w i * F.w j := by
  unfold netF
  rw [if_neg hij, F.pcor_eq hij, abs_mul, abs_mul, abs_of_pos (F.w_pos i), abs_of_pos (F.w_pos j)]

lemma netF_nonneg (i j : ι) : 0 ≤ netF F i j := by
  unfold netF; split_ifs
  · exact le_rfl
  · exact abs_nonneg _

lemma netF_symm (i j : ι) : netF F i j = netF F j i := by
  by_cases h : i = j
  · rw [h]
  · rw [netF_eq F h, netF_eq F (Ne.symm h), F.N_symm]; ring

lemma netF_le (i j : ι) : netF F i j ≤ |F.N (F.blk i) (F.blk j)| * F.w i * F.w j := by
  by_cases h : i = j
  · subst h
    have := F.w_pos i
    unfold netF; rw [if_pos rfl]; positivity
  · exact (netF_eq F h).le

/-- Block degree is at most `V_k ∑_b |N_kb| V_b`. -/
lemma blockdeg_le (k : β) : ∑ i ∈ univ.filter (fun i => F.blk i = k), deg (netF F) i ≤
    VF F k * ∑ b, |F.N k b| * VF F b := by
  unfold VF
  rw [sum_mul]
  refine sum_le_sum fun i hi => ?_
  have hik := (mem_filter.1 hi).2
  calc deg (netF F) i ≤ ∑ j, F.w i * (|F.N k (F.blk j)| * F.w j) := by
        unfold deg
        refine sum_le_sum fun j _ => (netF_le F i j).trans (le_of_eq ?_)
        rw [hik]; ring
    _ = F.w i * ∑ b, |F.N k b| * ∑ j ∈ univ.filter (fun j => F.blk j = b), F.w j := by
        rw [← mul_sum, ← sum_fiberwise univ F.blk (fun j => |F.N k (F.blk j)| * F.w j)]
        congr 1
        refine sum_congr rfl fun b _ => ?_
        rw [mul_sum]
        exact sum_congr rfl fun j hj => by rw [(mem_filter.1 hj).2]

lemma blockdeg_nonneg (k : β) : 0 ≤ ∑ i ∈ univ.filter (fun i => F.blk i = k), deg (netF F) i :=
  sum_nonneg fun i _ => sum_nonneg fun j _ => netF_nonneg F i j

/-- Weight between two blocks is exactly `|N_kc| V_k V_c`. -/
lemma between_eq {k c : β} (hkc : k ≠ c) : ∑ i ∈ univ.filter (fun i => F.blk i = k),
    ∑ j ∈ univ.filter (fun j => F.blk j = c), netF F i j = |F.N k c| * VF F k * VF F c := by
  unfold VF
  rw [mul_assoc, sum_mul_sum, mul_sum]
  refine sum_congr rfl fun i hi => ?_
  rw [mul_sum]
  refine sum_congr rfl fun j hj => ?_
  have hi := (mem_filter.1 hi).2
  have hj := (mem_filter.1 hj).2
  rw [netF_eq F (fun e => hkc (by rw [← hi, ← hj, e])), hi, hj]; ring

/-- **Merge criterion.** If `(∑_b |N_kb| V_b)(∑_b |N_cb| V_b) < |N_kc| T`, merging factors `k` and `c`
beats the true partition. -/
theorem merge_wins_model {k c : β} (hkc : k ≠ c) (hVk : 0 < VF F k) (hVc : 0 < VF F c)
    (hT : 0 < total (netF F))
    (h : (∑ b, |F.N k b| * VF F b) * (∑ b, |F.N c b| * VF F b) < |F.N k c| * total (netF F)) :
    modQ (netF F) F.blk < modQ (netF F) (merge F.blk k c) := by
  have hg := merge_gain_any (netF F) (netF_symm F) F.blk hkc
  have hB : ∑ i ∈ univ.filter (fun i => F.blk i = k), ∑ j ∈ univ.filter (fun j => F.blk j = c),
      B (netF F) i j = |F.N k c| * VF F k * VF F c -
      (∑ i ∈ univ.filter (fun i => F.blk i = k), deg (netF F) i) *
      (∑ i ∈ univ.filter (fun i => F.blk i = c), deg (netF F) i) / total (netF F) := by
    unfold B
    simp only [sum_sub_distrib]
    rw [between_eq F hkc, sum_mul_sum, sum_div]
    congr 1
    exact sum_congr rfl fun i _ => by rw [sum_div]
  have hdk := blockdeg_le F k
  have hdc := blockdeg_le F c
  have hdc0 := blockdeg_nonneg F c
  set Sk := ∑ b, |F.N k b| * VF F b
  set Sc := ∑ b, |F.N c b| * VF F b
  have hSk0 : 0 ≤ Sk := sum_nonneg fun b _ => mul_nonneg (abs_nonneg _)
    (sum_nonneg fun i _ => (F.w_pos i).le)
  have h1 : (∑ i ∈ univ.filter (fun i => F.blk i = k), deg (netF F) i) *
      (∑ i ∈ univ.filter (fun i => F.blk i = c), deg (netF F) i) <
      |F.N k c| * VF F k * VF F c * total (netF F) := by
    calc _ ≤ (VF F k * Sk) * (VF F c * Sc) := mul_le_mul hdk hdc hdc0 (by positivity)
      _ = (VF F k * VF F c) * (Sk * Sc) := by ring
      _ < (VF F k * VF F c) * (|F.N k c| * total (netF F)) :=
          mul_lt_mul_of_pos_left h (by positivity)
      _ = _ := by ring
  have h2 : (∑ i ∈ univ.filter (fun i => F.blk i = k), deg (netF F) i) *
      (∑ i ∈ univ.filter (fun i => F.blk i = c), deg (netF F) i) / total (netF F) <
      |F.N k c| * VF F k * VF F c := by rwa [div_lt_iff₀ hT]
  rw [hB] at hg
  linarith

/-- **Sherman–Morrison for the coupling matrix.** Two models with the same factor covariance whose
signal sums differ only by `s` at factor `m`. -/
lemma N_rankone {ι' : Type} [Fintype ι'] [DecidableEq ι'] (F' : SSModel ι' β) (m : β) {s : ℝ}
    (hs : 0 ≤ s) (hPhi : F'.Phi = F.Phi) (hSb : ∀ b, F'.Sb b = F.Sb b + if b = m then s else 0)
    (b c : β) : F'.N b c = F.N b c - s * F.N b m * F.N m c / (1 + s * F.N m m) := by
  have hd : 0 < 1 + s * F.N m m := by
    have := mul_nonneg hs (F.N_pd.diag_pos (i := m)).le
    linarith
  have hA₀ : (F.Phi⁻¹ + F.D) * F.N = 1 := by
    unfold SSModel.N
    exact Matrix.mul_nonsing_inv _ F.inner_pd.det_pos.ne'.isUnit
  have hA₀' : ∀ x y, ∑ j, (F.Phi⁻¹ + F.D) x j * F.N j y = if x = y then 1 else 0 := by
    intro x y
    rw [← Matrix.mul_apply, hA₀, Matrix.one_apply]
  have hA : ∀ x j, (F'.Phi⁻¹ + F'.D) x j =
      (F.Phi⁻¹ + F.D) x j + (if x = m then (if m = j then s else 0) else 0) := by
    intro x j
    rw [hPhi]
    simp only [Matrix.add_apply, SSModel.D, Matrix.diagonal_apply, hSb]
    by_cases hx : x = m
    · subst hx
      by_cases hj : x = j
      · subst hj; simp; ring
      · simp [hj]
    · by_cases hj : x = j
      · subst hj; simp [hx]
      · simp [hx, hj]
  have hinv : F'.N = Matrix.of fun b c =>
      F.N b c - s * F.N b m * F.N m c / (1 + s * F.N m m) := by
    have hdef : F'.N = (F'.Phi⁻¹ + F'.D)⁻¹ := rfl
    rw [hdef]
    apply Matrix.inv_eq_right_inv
    ext x y
    rw [Matrix.mul_apply, Matrix.one_apply]
    simp only [Matrix.of_apply]
    have hterm : ∀ j, (F'.Phi⁻¹ + F'.D) x j *
        (F.N j y - s * F.N j m * F.N m y / (1 + s * F.N m m)) =
        (F.Phi⁻¹ + F.D) x j * F.N j y
        - s * F.N m y / (1 + s * F.N m m) * ((F.Phi⁻¹ + F.D) x j * F.N j m)
        + (if x = m then (if m = j then s * (F.N j y - s * F.N j m * F.N m y / (1 + s * F.N m m))
            else 0) else 0) := by
      intro j; rw [hA]; split_ifs <;> ring
    rw [sum_congr rfl fun j _ => hterm j, sum_add_distrib, sum_sub_distrib, ← mul_sum, hA₀', hA₀']
    by_cases hx : x = m
    · subst hx
      simp only [ite_true, sum_ite_eq, mem_univ]
      field_simp
      ring
    · simp [hx]
  rw [hinv]; rfl

/-- Three factors: a nonzero partial covariance of factors 0 and 1 given factor 2 survives
conditioning on any items of factors 0 and 1. -/
lemma three_cond_any {ι : Type} [Fintype ι] [DecidableEq ι] (F : SSModel ι (Fin 3))
    (h : F.Phi 0 1 * F.Phi 2 2 ≠ F.Phi 0 2 * F.Phi 2 1) :
    F.N 0 1 * F.N 2 2 ≠ F.N 0 2 * F.N 2 1 := by
  intro hP
  apply h
  have hAP : (F.Phi⁻¹ + F.D) * F.N = 1 := by
    unfold SSModel.N
    exact Matrix.mul_nonsing_inv _ F.inner_pd.det_pos.ne'.isUnit
  have e1 := congrFun (congrFun hAP 0) 1
  have e2 := congrFun (congrFun hAP 0) 2
  have hoff : (F.Phi⁻¹ + F.D) 0 1 = F.Phi⁻¹ 0 1 := by simp [SSModel.D]
  simp only [Matrix.mul_apply, Fin.sum_univ_three, Matrix.one_apply] at e1 e2
  rw [hoff] at e1 e2
  norm_num at e1 e2
  have hminor : 0 < F.N 1 1 * F.N 2 2 - F.N 1 2 * F.N 2 1 := by
    have hsub := (F.N_pd.submatrix (e := ![1, 2]) (by decide)).det_pos
    rw [Matrix.det_fin_two] at hsub
    simpa using hsub
  have hq : F.Phi⁻¹ 0 1 = 0 := by
    have : F.Phi⁻¹ 0 1 * (F.N 1 1 * F.N 2 2 - F.N 1 2 * F.N 2 1) = 0 := by
      linear_combination F.N 2 2 * e1 - F.N 2 1 * e2 - (F.Phi⁻¹ 0 0 + F.D 0 0) * hP
    exact (mul_eq_zero.1 this).resolve_right hminor.ne'
  have hΦΦ : F.Phi⁻¹ * F.Phi = 1 := Matrix.nonsing_inv_mul _ F.Phi_pd.det_pos.ne'.isUnit
  have g1 := congrFun (congrFun hΦΦ 0) 1
  have g2 := congrFun (congrFun hΦΦ 0) 2
  simp only [Matrix.mul_apply, Fin.sum_univ_three, Matrix.one_apply] at g1 g2
  rw [hq] at g1 g2
  norm_num at g1 g2
  have h00 : 0 < F.Phi⁻¹ 0 0 := F.Phi_pd.inv.diag_pos
  have : F.Phi⁻¹ 0 0 * (F.Phi 0 1 * F.Phi 2 2 - F.Phi 0 2 * F.Phi 2 1) = 0 := by
    linear_combination F.Phi 2 2 * g1 - F.Phi 2 1 * g2
  linarith [(mul_eq_zero.1 this).resolve_left h00.ne']

end AnyModel

/-! ## Growing one scale -/

section Growing

variable {β : Type} [Fintype β] [DecidableEq β] (n : β → ℕ) {l θ : β → ℕ → ℝ} {Φ : Matrix β β ℝ}
  (hl : ∀ b j, 0 < l b j) (hθ : ∀ b j, 0 < θ b j) (hΦ : Φ.PosDef) (m : β)

/-- Factor `b` has the items `0, …, n b - 1`; item `j` has loading `l b j` and unique variance
`θ b j`. -/
def mdlA : SSModel (Σ b, Fin (n b)) β where
  blk := Sigma.fst
  lam i := l i.1 i.2
  theta i := θ i.1 i.2
  Phi := Φ
  lam_pos i := hl i.1 i.2
  theta_pos i := hθ i.1 i.2
  Phi_pd := hΦ

/-- Signal `λ²/θ` of item `j` of factor `b`. -/
noncomputable def sig (l θ : β → ℕ → ℝ) (b : β) (j : ℕ) : ℝ := l b j ^ 2 / θ b j

include hl hθ in
lemma sig_pos (b : β) (j : ℕ) : 0 < sig l θ b j := by
  unfold sig; have := hl b j; have := hθ b j; positivity

lemma sum_fst (g : β → ℕ → ℝ) (b : β) :
    ∑ i ∈ univ.filter (fun i : Σ b, Fin (n b) => i.1 = b), g i.1 i.2 = ∑ j ∈ range (n b), g b j := by
  rw [filter_fst, sum_map, Finset.sum_range]
  rfl

lemma mdlA_Sb (b : β) : (mdlA n hl hθ hΦ).Sb b = ∑ j ∈ range (n b), sig l θ b j :=
  sum_fst n (sig l θ) b

/-- Node factor as a function of the coupling `x = N_bb`. -/
noncomputable def wf (l θ : β → ℕ → ℝ) (x : ℝ) (b : β) (j : ℕ) : ℝ :=
  Real.sqrt (sig l θ b j / (1 - x * sig l θ b j))

lemma mdlA_w (i : Σ b, Fin (n b)) :
    (mdlA n hl hθ hΦ).w i = wf l θ ((mdlA n hl hθ hΦ).N i.1 i.1) i.1 i.2 := by
  have h : (mdlA n hl hθ hΦ).w i ^ 2 =
      sig l θ i.1 i.2 / (1 - (mdlA n hl hθ hΦ).N i.1 i.1 * sig l θ i.1 i.2) :=
    (mdlA n hl hθ hΦ).w_sq i
  unfold wf
  rw [← h, Real.sqrt_sq ((mdlA n hl hθ hΦ).w_pos i).le]

lemma mdlA_V (b : β) : VF (mdlA n hl hθ hΦ) b =
    ∑ j ∈ range (n b), wf l θ ((mdlA n hl hθ hΦ).N b b) b j := by
  rw [← sum_fst n (fun b j => wf l θ ((mdlA n hl hθ hΦ).N b b) b j) b]
  exact sum_congr rfl fun i _ => mdlA_w n hl hθ hΦ i

/-- Posterior covariance of the factors given the items of all factors except `m`. -/
noncomputable def postA : Matrix β β ℝ := (mdlA (Function.update n m 0) hl hθ hΦ).N

set_option maxHeartbeats 2000000 in
/-- **Theorem (long scales merge other scales, any items).** Any number of factors, any
positive-definite factor covariance `Φ`, any loadings and unique variances. Let the items of factor
`m` have signals `λ²/θ` in `[τ, M]` with `τ > 0`. If factors `k` and `c` are still correlated given
factor `m` and the items of the remaining factors, then for every large enough number `N` of items
on factor `m`, merging `k` and `c` scores strictly higher than the true partition. -/
theorem long_scale_merges_any (hn : ∀ b, b ≠ m → 1 ≤ n b) {τ M : ℝ} (hτ : 0 < τ)
    (hτm : ∀ j, τ ≤ sig l θ m j) (hMm : ∀ j, sig l θ m j ≤ M) {k c : β} (hkc : k ≠ c) (hkm : k ≠ m)
    (hcm : c ≠ m) (hL : postA n hl hθ hΦ m k c * postA n hl hθ hΦ m m m ≠
      postA n hl hθ hΦ m k m * postA n hl hθ hΦ m m c) :
    ∃ N₀ : ℕ, ∀ N ≥ N₀,
      modQ (netF (mdlA (Function.update n m N) hl hθ hΦ)) Sigma.fst <
        modQ (netF (mdlA (Function.update n m N) hl hθ hΦ)) (merge Sigma.fst k c) := by
  set F₀ := mdlA (Function.update n m 0) hl hθ hΦ with hF₀
  set P : Matrix β β ℝ := postA n hl hθ hΦ m with hPdef
  have hP0 : ∀ b, 0 < P b b := fun b => F₀.N_pd.diag_pos
  set p := P m m with hp
  have hp0 : 0 < p := hP0 m
  have hM : 0 < M := hτ.trans_le ((hτm 0).trans (hMm 0))
  -- the limit coupling
  set L := P k c - P k m * P m c / p with hLdef
  have hL0 : 0 < |L| := by
    rw [abs_pos, hLdef]; intro h; apply hL
    field_simp at h; linarith
  -- constants
  set κ := Real.sqrt ((1 + M * p) / τ) with hκ
  have hκ0 : 0 ≤ κ := Real.sqrt_nonneg _
  set V₀ : β → ℝ := fun b => ∑ j ∈ range (n b), wf l θ (P b b) b j with hV₀
  have hV₀0 : ∀ b, 0 ≤ V₀ b := fun b => sum_nonneg fun j _ => Real.sqrt_nonneg _
  set cb : β → β → ℝ := fun x b => if b = m then |P x m| * κ / p else
    (|P x b| + |P x m| * |P m b| / p) * V₀ b with hcb
  have hcb0 : ∀ x b, 0 ≤ cb x b := by
    intro x b; simp only [hcb]
    have := hV₀0 b
    split_ifs <;> positivity
  set Ck := ∑ b, cb k b
  set Cc := ∑ b, cb c b
  have hCk : 0 ≤ Ck := sum_nonneg fun b _ => hcb0 k b
  have hCc : 0 ≤ Cc := sum_nonneg fun b _ => hcb0 c b
  set δ := τ * p / (1 + M * p) with hδ
  have hδ0 : 0 < δ := by positivity
  set X := 2 * |P k m * P m c| / (p * (τ * p) * |L|) with hX
  set Y := 2 * (Ck * Cc) / (|L| * δ) with hY
  have hX0 : 0 ≤ X := by positivity
  have hY0 : 0 ≤ Y := by positivity
  obtain ⟨N₀, hN₀⟩ := exists_nat_gt (X + Y + 1)
  refine ⟨N₀, fun N hN => ?_⟩
  have hNr : X + Y + 1 < N := hN₀.trans_le (by exact_mod_cast hN)
  have hN1' : (1 : ℝ) ≤ N := by linarith
  have hN1 : 1 ≤ N := by exact_mod_cast hN1'
  set F := mdlA (Function.update n m N) hl hθ hΦ with hF
  -- the signal sum of factor `m`
  set s := ∑ j ∈ range N, sig l θ m j with hs
  have hsτ : N * τ ≤ s := by
    calc (N : ℝ) * τ = ∑ _j ∈ range N, τ := by simp
      _ ≤ s := sum_le_sum fun j _ => hτm j
  have hsM : s ≤ N * M := by
    calc s ≤ ∑ _j ∈ range N, M := sum_le_sum fun j _ => hMm j
      _ = N * M := by simp
  have hs0 : 0 < s := lt_of_lt_of_le (by positivity) hsτ
  have hsj : ∀ j, j < N → sig l θ m j ≤ s := fun j hj =>
    single_le_sum (f := fun j => sig l θ m j) (fun i _ => (sig_pos hl hθ m i).le)
      (mem_range.2 hj)
  have hd : 0 < 1 + s * p := by positivity
  -- closed form of the coupling matrix
  have hNF : ∀ x y, F.N x y = P x y - s * P x m * P m y / (1 + s * p) := by
    intro x y
    refine N_rankone F₀ F m hs0.le rfl (fun b => ?_) x y
    rw [hF, hF₀, mdlA_Sb, mdlA_Sb]
    by_cases hb : b = m
    · subst hb; simp [hs]
    · simp [hb, Function.update_of_ne hb]
  have hNxm : ∀ x, F.N x m = P x m / (1 + s * p) := by
    intro x; rw [hNF, ← hp]; field_simp; ring
  have hsymm : ∀ x y, P x y = P y x := fun x y => F₀.N_symm x y
  have hNmm : F.N m m = p / (1 + s * p) := hNxm m
  -- node factors
  have hV : ∀ b, b ≠ m → VF F b ≤ V₀ b := by
    intro b hb
    rw [hF, mdlA_V, Function.update_of_ne hb]
    refine sum_le_sum fun j hj => ?_
    have hnb : j < Function.update n m 0 b := by
      rw [Function.update_of_ne hb]; exact mem_range.1 hj
    have hgap : 0 < 1 - P b b * sig l θ b j := F₀.gap_pos ⟨b, ⟨j, hnb⟩⟩
    have hle : F.N b b ≤ P b b := by
      rw [hNF, hsymm m b]
      have : 0 ≤ s * P b m * P b m / (1 + s * p) := by
        rw [mul_assoc]; exact div_nonneg (mul_nonneg hs0.le (mul_self_nonneg _)) hd.le
      linarith
    have ht := sig_pos hl hθ b j
    exact Real.sqrt_le_sqrt (div_le_div_of_nonneg_left ht.le hgap
      (by linarith [mul_le_mul_of_nonneg_right hle ht.le]))
  have hwm : ∀ j, j < N → Real.sqrt τ ≤ wf l θ (F.N m m) m j ∧
      wf l θ (F.N m m) m j ≤ κ * sig l θ m j := by
    intro j hj
    have ht := sig_pos hl hθ m j
    set t := sig l θ m j with htdef
    have hts := hsj j hj
    have hgap : 1 / (1 + M * p) ≤ 1 - F.N m m * t := by
      rw [hNmm]
      have h1 : p / (1 + s * p) * t ≤ M * p / (1 + M * p) := by
        rw [div_mul_eq_mul_div, div_le_div_iff₀ hd (by positivity)]
        have h2 : t * p ≤ M * p := mul_le_mul_of_nonneg_right (hMm j) hp0.le
        have h3 : t * p * (M * p) ≤ s * p * (M * p) :=
          mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right hts hp0.le) (by positivity)
        nlinarith
      have h2 : 1 / (1 + M * p) = 1 - M * p / (1 + M * p) := by field_simp; ring
      linarith
    have hg0 : 0 < 1 / (1 + M * p) := by positivity
    have hgpos : 0 < 1 - F.N m m * t := hg0.trans_le hgap
    have hNm0 : 0 ≤ F.N m m * t := by rw [hNmm]; positivity
    constructor
    · refine Real.sqrt_le_sqrt ?_
      rw [le_div_iff₀ hgpos]
      have := hτm j
      nlinarith
    · unfold wf
      rw [Real.sqrt_le_left (by positivity), mul_pow, hκ, Real.sq_sqrt (by positivity)]
      calc t / (1 - F.N m m * t) ≤ t / (1 / (1 + M * p)) :=
            div_le_div_of_nonneg_left ht.le hg0 hgap
        _ = (1 + M * p) / τ * (τ * t) := by field_simp
        _ ≤ (1 + M * p) / τ * t ^ 2 := by
            refine mul_le_mul_of_nonneg_left ?_ (by positivity)
            have := hτm j
            nlinarith
  have hwb : ∀ b, b = m → ∀ j, j < N → Real.sqrt τ ≤ wf l θ (F.N b b) b j := by
    intro b hb; rw [hb]; exact fun j hj => (hwm j hj).1
  have hVm : VF F m ≤ κ * s := by
    rw [hF, mdlA_V, Function.update_self, hs, mul_sum]
    exact sum_le_sum fun j hj => (hwm j (mem_range.1 hj)).2
  have hVnn : ∀ b, 0 ≤ VF F b := fun b => sum_nonneg fun i _ => (F.w_pos i).le
  have hVpos : ∀ b, b ≠ m → 0 < VF F b := by
    intro b hb
    have hnb : 1 ≤ Function.update n m N b := by rw [Function.update_of_ne hb]; exact hn b hb
    refine sum_pos (fun i _ => F.w_pos i) ⟨⟨b, ⟨0, hnb⟩⟩, ?_⟩
    exact mem_filter.2 ⟨mem_univ _, rfl⟩
  -- each factor's contribution to a degree is bounded
  have hterm : ∀ x b, |F.N x b| * VF F b ≤ cb x b := by
    intro x b
    by_cases hb : b = m
    · subst hb
      simp only [hcb, if_true]
      rw [hNxm, abs_div, abs_of_pos hd]
      calc |P x b| / (1 + s * p) * VF F b ≤ |P x b| / (1 + s * p) * (κ * s) :=
            mul_le_mul_of_nonneg_left hVm (by positivity)
        _ = |P x b| * κ * (s / (1 + s * p)) := by ring
        _ ≤ |P x b| * κ * (1 / p) := by
            refine mul_le_mul_of_nonneg_left ?_ (by positivity)
            rw [div_le_div_iff₀ hd hp0]; linarith
        _ = _ := by ring
    · simp only [hcb, if_neg hb]
      refine mul_le_mul ?_ (hV b hb) (hVnn b) (by positivity)
      rw [hNF]
      have h2 : |s * P x m * P m b / (1 + s * p)| ≤ |P x m| * |P m b| / p := by
        have e : |s * P x m * P m b| = s * (|P x m| * |P m b|) := by
          rw [mul_assoc, abs_mul, abs_mul (P x m), abs_of_pos hs0]
        rw [abs_div, abs_of_pos hd, e, div_le_div_iff₀ hd hp0]
        have : 0 ≤ |P x m| * |P m b| := by positivity
        nlinarith
      calc |P x b - s * P x m * P m b / (1 + s * p)| ≤
            |P x b| + |s * P x m * P m b / (1 + s * p)| := abs_sub _ _
        _ ≤ _ := by linarith
  have hSk : ∑ b, |F.N k b| * VF F b ≤ Ck := sum_le_sum fun b _ => hterm k b
  have hSc : ∑ b, |F.N c b| * VF F b ≤ Cc := sum_le_sum fun b _ => hterm c b
  have hSc0 : 0 ≤ ∑ b, |F.N c b| * VF F b :=
    sum_nonneg fun b _ => mul_nonneg (abs_nonneg _) (hVnn b)
  -- the total weight grows
  have htot : ((N : ℝ) - 1) * δ ≤ total (netF F) := by
    have h1 : ∑ i ∈ univ.filter (fun i => F.blk i = m), ∑ j ∈ univ.filter (fun j => F.blk j = m),
        (if i = j then 0 else F.N m m * τ) ≤ total (netF F) := by
      unfold total deg
      refine le_trans (sum_le_sum fun i hi => ?_) (sum_le_sum_of_subset_of_nonneg
        (filter_subset (fun i => F.blk i = m) univ)
        (fun i _ _ => sum_nonneg fun j _ => netF_nonneg F i j))
      refine le_trans (sum_le_sum fun j hj => ?_) (sum_le_sum_of_subset_of_nonneg
        (filter_subset (fun j => F.blk j = m) univ) (fun j _ _ => netF_nonneg F i j))
      by_cases hij : i = j
      · rw [if_pos hij]; exact netF_nonneg F i j
      · rw [if_neg hij, netF_eq F hij, (mem_filter.1 hi).2, (mem_filter.1 hj).2, hNmm,
          abs_of_pos (by positivity), mul_assoc]
        have hw : ∀ i : Σ b, Fin (Function.update n m N b), F.blk i = m →
            Real.sqrt τ ≤ F.w i := by
          intro i hi
          have hi' : i.1 = m := hi
          have hlt : (i.2 : ℕ) < N := by
            have h1 := i.2.2
            have h2 : Function.update n m N i.1 = N := by rw [hi']; exact Function.update_self ..
            omega
          rw [hF, mdlA_w]
          exact hwb i.1 hi' i.2 hlt
        refine mul_le_mul_of_nonneg_left ?_ (by positivity)
        calc τ = Real.sqrt τ * Real.sqrt τ := (Real.mul_self_sqrt hτ.le).symm
          _ ≤ F.w i * F.w j := mul_le_mul (hw i (mem_filter.1 hi).2) (hw j (mem_filter.1 hj).2)
              (Real.sqrt_nonneg _) (F.w_pos i).le
    have hcard : (univ.filter (fun i : Σ b, Fin (Function.update n m N b) => F.blk i = m)).card = N := by
      have := sz_fst (Function.update n m N) m
      rw [Function.update_self] at this
      exact this
    have h2 : ∑ i ∈ univ.filter (fun i => F.blk i = m), ∑ j ∈ univ.filter (fun j => F.blk j = m),
        (if i = j then 0 else F.N m m * τ) = N * ((N - 1) * (F.N m m * τ)) := by
      have h3 : ∀ i ∈ univ.filter (fun i => F.blk i = m),
          ∑ j ∈ univ.filter (fun j => F.blk j = m), (if i = j then 0 else F.N m m * τ) =
            (N - 1) * (F.N m m * τ) := by
        intro i hi
        have : ∀ j, (if i = j then (0 : ℝ) else F.N m m * τ) =
            F.N m m * τ - (if i = j then F.N m m * τ else 0) := by
          intro j; split_ifs <;> ring
        rw [sum_congr rfl fun j _ => this j, sum_sub_distrib, sum_const, hcard, sum_ite_eq,
          if_pos hi, nsmul_eq_mul]
        ring
      rw [sum_congr rfl h3, sum_const, hcard, nsmul_eq_mul]
    rw [h2, hNmm] at h1
    refine le_trans ?_ h1
    have h4 : δ ≤ N * (p / (1 + s * p) * τ) := by
      rw [hδ, show (N : ℝ) * (p / (1 + s * p) * τ) = N * p * τ / (1 + s * p) by ring,
        div_le_div_iff₀ (by positivity) hd]
      have h5 : s * p ≤ N * M * p := mul_le_mul_of_nonneg_right hsM hp0.le
      have h6 : 0 ≤ τ * p := by positivity
      nlinarith [mul_le_mul_of_nonneg_left h5 h6]
    calc ((N : ℝ) - 1) * δ ≤ (N - 1) * (N * (p / (1 + s * p) * τ)) :=
          mul_le_mul_of_nonneg_left h4 (by linarith)
      _ = _ := by ring
  have hTpos : 0 < total (netF F) := by
    refine lt_of_lt_of_le (mul_pos ?_ hδ0) htot
    by_contra h
    linarith
  -- the coupling of `k` and `c` stays at least `|L| / 2`
  have hcoup : |L| / 2 ≤ |F.N k c| := by
    have e : F.N k c = L + P k m * P m c / (p * (1 + s * p)) := by
      rw [hNF, hLdef]; field_simp; ring
    have hsmall : |P k m * P m c / (p * (1 + s * p))| ≤ |L| / 2 := by
      rw [abs_div, abs_of_pos (by positivity : 0 < p * (1 + s * p)), div_le_iff₀ (by positivity)]
      have h1 : X * (p * (τ * p) * |L|) = 2 * |P k m * P m c| := by
        rw [hX]; exact div_mul_cancel₀ _ (by positivity)
      have h2 : X * (p * (τ * p) * |L|) ≤ N * (p * (τ * p) * |L|) :=
        mul_le_mul_of_nonneg_right (by linarith) (by positivity)
      have h3 : N * τ * (p * p * |L|) ≤ s * (p * p * |L|) :=
        mul_le_mul_of_nonneg_right hsτ (by positivity)
      have h4 : 0 ≤ p * |L| := by positivity
      nlinarith
    rw [e]
    have := abs_sub_abs_le_abs_sub L (-(P k m * P m c / (p * (1 + s * p))))
    rw [abs_neg, sub_neg_eq_add] at this
    linarith
  have hkey : Ck * Cc < |L| / 2 * ((N - 1) * δ) := by
    have h1 : Y * (|L| * δ) = 2 * (Ck * Cc) := by
      rw [hY]; exact div_mul_cancel₀ _ (by positivity)
    have h2 : Y * (|L| * δ) < (N - 1) * (|L| * δ) :=
      mul_lt_mul_of_pos_right (by linarith) (by positivity)
    nlinarith
  refine merge_wins_model F hkc (hVpos k hkm) (hVpos c hcm) hTpos ?_
  calc (∑ b, |F.N k b| * VF F b) * (∑ b, |F.N c b| * VF F b) ≤ Ck * Cc :=
        mul_le_mul hSk hSc hSc0 hCk
    _ < |L| / 2 * ((N - 1) * δ) := hkey
    _ ≤ |F.N k c| * total (netF F) :=
        mul_le_mul hcoup htot (mul_nonneg (by linarith) hδ0.le) (abs_nonneg _)

end Growing

/-- **Theorem (three factors, any items).** Fix two scales with any loadings. If their factors have a
nonzero partial covariance given a third factor, then once the third scale is long enough,
modularity prefers to merge the first two. -/
theorem three_factors_any (n : Fin 3 → ℕ) {l θ : Fin 3 → ℕ → ℝ} {Φ : Matrix (Fin 3) (Fin 3) ℝ}
    (hl : ∀ b j, 0 < l b j) (hθ : ∀ b j, 0 < θ b j) (hΦ : Φ.PosDef) (h0 : 1 ≤ n 0) (h1 : 1 ≤ n 1)
    {τ M : ℝ} (hτ : 0 < τ) (hτm : ∀ j, τ ≤ sig l θ 2 j) (hMm : ∀ j, sig l θ 2 j ≤ M)
    (h : Φ 0 1 * Φ 2 2 ≠ Φ 0 2 * Φ 2 1) :
    ∃ N₀ : ℕ, ∀ N ≥ N₀,
      modQ (netF (mdlA (Function.update n 2 N) hl hθ hΦ)) Sigma.fst <
        modQ (netF (mdlA (Function.update n 2 N) hl hθ hΦ)) (merge Sigma.fst 0 1) := by
  refine long_scale_merges_any n hl hθ hΦ 2 (fun b hb => ?_) hτ hτm hMm (by decide) (by decide)
    (by decide) (three_cond_any (mdlA (Function.update n 2 0) hl hθ hΦ) h)
  fin_cases b
  · exact h0
  · exact h1
  · exact absurd rfl hb

end EGAM

#print axioms EGAM.merge_gain_any
#print axioms EGAM.merge_wins_model
#print axioms EGAM.long_scale_merges_any
#print axioms EGAM.three_factors_any
