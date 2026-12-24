import EGAManyFactors

/-!
# Long scales merge other scales, for arbitrary factor correlations

`EGAManyFactors.eventually_breaks` assumes that all factors have the same correlation. Here the
factor covariance matrix `Φ` is any positive-definite matrix.

Fix every factor except factor `m`, and let its number of items `N` grow. Let `P` be the posterior
covariance matrix of the factors given the items of all factors except `m` (`postC`).

* `N_update`: the coupling matrix with `N` items on factor `m`, in closed form (Sherman–Morrison).
* `long_scale_merges`: if `P_kc P_mm ≠ P_km P_mc`, then for all large `N` merging factors `k` and `c`
  scores strictly higher than the true partition. The condition says that factors `k` and `c` stay
  correlated once factor `m` is known (and the items of the remaining factors are given).
* `three_factors`: for three factors the condition is `φ₀₁ φ₂₂ ≠ φ₀₂ φ₂₁`, that is, factors 0 and 1
  have a nonzero partial correlation given factor 2. It does not involve the items at all.

So the only escape is that the long factor screens off the other two from each other, for example
because it is their only common cause.
-/

open Finset

set_option linter.unusedSectionVars false
set_option linter.deprecated false
set_option linter.unusedSimpArgs false
set_option linter.unusedVariables false

namespace EGAM

open EGA FactorNetworks

section General

variable {β : Type} [Fintype β] [DecidableEq β] (n : β → ℕ) {l θ : β → ℝ} {Φ : Matrix β β ℝ}
  (hl : ∀ b, 0 < l b) (hθ : ∀ b, 0 < θ b) (hΦ : Φ.PosDef) (m : β)

/-- Posterior covariance of the factors given the items of all factors except `m`. -/
noncomputable def postC : Matrix β β ℝ := (mdl (Function.update n m 0) hl hθ hΦ).N

lemma postC_pos (b : β) : 0 < postC n hl hθ hΦ m b b :=
  (mdl (Function.update n m 0) hl hθ hΦ).N_pd.diag_pos

lemma postC_symm (b c : β) : postC n hl hθ hΦ m b c = postC n hl hθ hΦ m c b :=
  (mdl (Function.update n m 0) hl hθ hΦ).N_symm b c

/-- **The coupling matrix with `N` items on factor `m`.** -/
lemma N_update (N : ℕ) (b c : β) : (mdl (Function.update n m N) hl hθ hΦ).N b c =
    postC n hl hθ hΦ m b c - N * tt l θ m * postC n hl hθ hΦ m b m * postC n hl hθ hΦ m m c /
      (1 + N * tt l θ m * postC n hl hθ hΦ m m m) := by
  set F₀ := mdl (Function.update n m 0) hl hθ hΦ with hF₀
  set F := mdl (Function.update n m N) hl hθ hΦ with hF
  set P := postC n hl hθ hΦ m with hP
  set s := (N : ℝ) * tt l θ m with hs
  have hs0 : 0 ≤ s := mul_nonneg (Nat.cast_nonneg _) (tt_pos hl hθ m).le
  have hd : 0 < 1 + s * P m m := by
    have := postC_pos n hl hθ hΦ m m
    have : 0 ≤ s * P m m := mul_nonneg hs0 this.le
    linarith
  have hA₀ : (F₀.Phi⁻¹ + F₀.D) * P = 1 := by
    rw [hP, postC, SSModel.N]
    exact Matrix.mul_nonsing_inv _ F₀.inner_pd.det_pos.ne'.isUnit
  have hA₀' : ∀ x y, ∑ j, (F₀.Phi⁻¹ + F₀.D) x j * P j y = if x = y then 1 else 0 := by
    intro x y
    rw [← Matrix.mul_apply, hA₀, Matrix.one_apply]
  have hA : ∀ x j, (F.Phi⁻¹ + F.D) x j =
      (F₀.Phi⁻¹ + F₀.D) x j + (if x = m then (if m = j then s else 0) else 0) := by
    intro x j
    rw [show F.Phi = F₀.Phi from rfl]
    simp only [Matrix.add_apply, SSModel.D, Matrix.diagonal_apply, hF, hF₀, mdl_Sb]
    by_cases hx : x = m
    · subst hx
      by_cases hj : x = j
      · subst hj; simp [hs]
      · simp [hj]
    · by_cases hj : x = j
      · subst hj; simp [hx, Function.update_of_ne hx]
      · simp [hx, hj]
  have hinv : F.N = Matrix.of fun b c => P b c - s * P b m * P m c / (1 + s * P m m) := by
    unfold SSModel.N
    apply Matrix.inv_eq_right_inv
    ext x y
    rw [Matrix.mul_apply, Matrix.one_apply]
    simp only [Matrix.of_apply]
    have hterm : ∀ j, (F.Phi⁻¹ + F.D) x j * (P j y - s * P j m * P m y / (1 + s * P m m)) =
        (F₀.Phi⁻¹ + F₀.D) x j * P j y
        - s * P m y / (1 + s * P m m) * ((F₀.Phi⁻¹ + F₀.D) x j * P j m)
        + (if x = m then (if m = j then s * (P j y - s * P j m * P m y / (1 + s * P m m)) else 0)
            else 0) := by
      intro j; rw [hA]; split_ifs <;> ring
    rw [sum_congr rfl fun j _ => hterm j, sum_add_distrib, sum_sub_distrib, ← mul_sum, hA₀', hA₀']
    by_cases hx : x = m
    · subst hx
      simp only [ite_true, sum_ite_eq, mem_univ]
      field_simp
      ring
    · simp [hx]
  rw [hinv]; rfl

/-- Couplings of factor `m` shrink as it gets longer. -/
lemma N_update_m (N : ℕ) (b : β) : (mdl (Function.update n m N) hl hθ hΦ).N b m =
    postC n hl hθ hΦ m b m / (1 + N * tt l θ m * postC n hl hθ hΦ m m m) := by
  have hP := postC_pos n hl hθ hΦ m m
  have ht := tt_pos hl hθ m
  have hd : 0 < 1 + N * tt l θ m * postC n hl hθ hΦ m m m := by positivity
  rw [N_update]; field_simp; ring

/-- Bounds on the node factors that do not depend on the length of factor `m`. -/
noncomputable def wbar (b : β) : ℝ :=
  if b = m then Real.sqrt (tt l θ m * (1 + tt l θ m * postC n hl hθ hΦ m m m))
  else wB (Function.update n m 0) hl hθ hΦ b

lemma wbar_nonneg (b : β) : 0 ≤ wbar n hl hθ hΦ m b := by
  unfold wbar wB; split_ifs <;> exact Real.sqrt_nonneg _

lemma w_le_wbar {N : ℕ} (hN : 1 ≤ N) (hn : ∀ b, b ≠ m → 1 ≤ n b) (b : β) :
    wB (Function.update n m N) hl hθ hΦ b ≤ wbar n hl hθ hΦ m b := by
  have hP := postC_pos n hl hθ hΦ m m
  have ht := tt_pos hl hθ m
  have hN' : (1 : ℝ) ≤ N := by exact_mod_cast hN
  unfold wbar
  by_cases hb : b = m
  · subst hb
    rw [if_pos rfl]
    unfold wB
    apply Real.sqrt_le_sqrt
    rw [N_update_m]
    set P := postC n hl hθ hΦ b b b
    set t := tt l θ b
    have hd : 0 < 1 + N * t * P := by positivity
    have h1 : 1 / (1 + t * P) ≤ 1 - P / (1 + N * t * P) * t := by
      have h2 : P / (1 + N * t * P) * t ≤ t * P / (1 + t * P) := by
        rw [div_mul_eq_mul_div, div_le_div_iff₀ hd (by positivity)]
        have : 0 ≤ (N - 1) * (t * P) * (t * P) := by
          have : 0 ≤ (N : ℝ) - 1 := by linarith
          positivity
        nlinarith
      have h3 : 1 / (1 + t * P) = 1 - t * P / (1 + t * P) := by field_simp; ring
      linarith
    have h4 : 0 < 1 / (1 + t * P) := by positivity
    calc t / (1 - P / (1 + N * t * P) * t) ≤ t / (1 / (1 + t * P)) :=
          div_le_div_of_nonneg_left ht.le h4 h1
      _ = t * (1 + t * P) := by field_simp
  · rw [if_neg hb]
    unfold wB
    apply Real.sqrt_le_sqrt
    have hnb : 1 ≤ Function.update n m 0 b := by rw [Function.update_of_ne hb]; exact hn b hb
    have hgap : 0 < 1 - (mdl (Function.update n m 0) hl hθ hΦ).N b b * tt l θ b :=
      (mdl (Function.update n m 0) hl hθ hΦ).gap_pos ⟨b, ⟨0, hnb⟩⟩
    have htb := tt_pos hl hθ b
    refine div_le_div_of_nonneg_left htb.le hgap ?_
    have hle : (mdl (Function.update n m N) hl hθ hΦ).N b b ≤
        (mdl (Function.update n m 0) hl hθ hΦ).N b b := by
      rw [N_update, postC_symm n hl hθ hΦ m m b]
      have : 0 ≤ N * tt l θ m * postC n hl hθ hΦ m b m * postC n hl hθ hΦ m b m /
          (1 + N * tt l θ m * postC n hl hθ hΦ m m m) := by
        rw [mul_assoc (N * tt l θ m)]
        exact div_nonneg (mul_nonneg (by positivity) (mul_self_nonneg _)) (by positivity)
      have e : postC n hl hθ hΦ m b b = (mdl (Function.update n m 0) hl hθ hΦ).N b b := rfl
      linarith
    linarith [mul_le_mul_of_nonneg_right hle htb.le]

/-- Bound on factor `c`'s contribution to a degree in factor `k`, uniform in the length of `m`. -/
noncomputable def cbar (k c : β) : ℝ :=
  if c = m then |postC n hl hθ hΦ m k m| / (tt l θ m * postC n hl hθ hΦ m m m) * wbar n hl hθ hΦ m m
  else n c * (|postC n hl hθ hΦ m k c| + |postC n hl hθ hΦ m k m| * |postC n hl hθ hΦ m m c| /
    postC n hl hθ hΦ m m m) * wbar n hl hθ hΦ m c

lemma cbar_nonneg (k c : β) : 0 ≤ cbar n hl hθ hΦ m k c := by
  have hP := postC_pos n hl hθ hΦ m m
  have ht := tt_pos hl hθ m
  have := wbar_nonneg n hl hθ hΦ m c
  have := wbar_nonneg n hl hθ hΦ m m
  unfold cbar; split_ifs <;> positivity

lemma term_le {N : ℕ} (hN : 1 ≤ N) (hn : ∀ b, b ≠ m → 1 ≤ n b) (k c : β) :
    (Function.update n m N c : ℝ) * kap (Function.update n m N) hl hθ hΦ k c ≤
      wB (Function.update n m N) hl hθ hΦ k * cbar n hl hθ hΦ m k c := by
  have hP := postC_pos n hl hθ hΦ m m
  have ht := tt_pos hl hθ m
  have hN' : (1 : ℝ) ≤ N := by exact_mod_cast hN
  have hwk : 0 ≤ wB (Function.update n m N) hl hθ hΦ k := Real.sqrt_nonneg _
  have hwc := w_le_wbar n hl hθ hΦ m hN hn c
  have hwc0 : 0 ≤ wB (Function.update n m N) hl hθ hΦ c := Real.sqrt_nonneg _
  have hd : 0 < 1 + N * tt l θ m * postC n hl hθ hΦ m m m := by positivity
  unfold kap cbar
  by_cases hc : c = m
  · subst hc
    rw [if_pos rfl, Function.update_self, N_update_m, abs_div, abs_of_pos hd]
    set P := postC n hl hθ hΦ c c c
    set R := |postC n hl hθ hΦ c k c|
    set t := tt l θ c
    have h1 : (N : ℝ) * (R / (1 + N * t * P)) ≤ R / (t * P) := by
      rw [mul_div_assoc', div_le_div_iff₀ hd (by positivity)]
      have : 0 ≤ R := abs_nonneg _
      nlinarith
    calc (N : ℝ) * (R / (1 + N * t * P) * wB (Function.update n c N) hl hθ hΦ k *
          wB (Function.update n c N) hl hθ hΦ c)
        = wB (Function.update n c N) hl hθ hΦ k * ((N * (R / (1 + N * t * P))) *
          wB (Function.update n c N) hl hθ hΦ c) := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_left (mul_le_mul h1 hwc hwc0 (by positivity)) hwk
  · rw [if_neg hc, Function.update_of_ne hc, N_update]
    set P := postC n hl hθ hΦ m m m
    set t := tt l θ m
    set x := postC n hl hθ hΦ m k m
    set y := postC n hl hθ hΦ m m c
    set z := postC n hl hθ hΦ m k c
    have h1 : |z - N * t * x * y / (1 + N * t * P)| ≤ |z| + |x| * |y| / P := by
      have h2 : |N * t * x * y / (1 + N * t * P)| ≤ |x| * |y| / P := by
        have e : |N * t * x * y| = N * t * (|x| * |y|) := by
          rw [mul_assoc, abs_mul, abs_mul x y, abs_of_nonneg (by positivity : (0 : ℝ) ≤ N * t)]
        rw [abs_div, abs_of_pos hd, e, div_le_div_iff₀ hd hP]
        have : 0 ≤ |x| * |y| := by positivity
        nlinarith
      calc |z - N * t * x * y / (1 + N * t * P)| ≤ |z| + |N * t * x * y / (1 + N * t * P)| :=
            abs_sub _ _
        _ ≤ _ := by linarith
    calc (n c : ℝ) * (|z - N * t * x * y / (1 + N * t * P)| *
          wB (Function.update n m N) hl hθ hΦ k * wB (Function.update n m N) hl hθ hΦ c)
        = wB (Function.update n m N) hl hθ hΦ k * ((n c * |z - N * t * x * y / (1 + N * t * P)|) *
          wB (Function.update n m N) hl hθ hΦ c) := by ring
      _ ≤ _ := mul_le_mul_of_nonneg_left (mul_le_mul
          (mul_le_mul_of_nonneg_left h1 (Nat.cast_nonneg _)) hwc hwc0 (by positivity)) hwk

/-- Degrees stay bounded as factor `m` gets longer. -/
lemma deg_le {N : ℕ} (hN : 1 ≤ N) (hn : ∀ b, b ≠ m → 1 ≤ n b) (k : β) :
    dF (Function.update n m N) hl hθ hΦ k ≤
      wB (Function.update n m N) hl hθ hΦ k * ∑ c, cbar n hl hθ hΦ m k c := by
  unfold dF dg
  simp only [sz_fst]
  have h2 := sum_le_sum fun c (_ : c ∈ univ) => term_le n hl hθ hΦ m hN hn k c
  rw [← mul_sum] at h2
  linarith [kap_nonneg (Function.update n m N) hl hθ hΦ k k]

/-- The total weight grows at least linearly in the length of factor `m`. -/
lemma vol_ge {N : ℕ} (hN : 1 ≤ N) (hn : ∀ b, b ≠ m → 1 ≤ n b) :
    ((N : ℝ) - 1) * (tt l θ m * postC n hl hθ hΦ m m m / (1 + tt l θ m * postC n hl hθ hΦ m m m)) ≤
      vF (Function.update n m N) hl hθ hΦ := by
  have hP := postC_pos n hl hθ hΦ m m
  have ht := tt_pos hl hθ m
  have hN' : (1 : ℝ) ≤ N := by exact_mod_cast hN
  have hn' : ∀ b, 1 ≤ Function.update n m N b := by
    intro b
    by_cases hb : b = m
    · subst hb; simpa using hN
    · rw [Function.update_of_ne hb]; exact hn b hb
  refine le_trans ?_ (vF_ge (Function.update n m N) hl hθ hΦ hn' m)
  have hd : 0 < 1 + N * tt l θ m * postC n hl hθ hΦ m m m := by positivity
  have hgap : 0 < 1 - (mdl (Function.update n m N) hl hθ hΦ).N m m * tt l θ m :=
    (mdl (Function.update n m N) hl hθ hΦ).gap_pos ⟨m, ⟨0, hn' m⟩⟩
  have hNm : 0 < (mdl (Function.update n m N) hl hθ hΦ).N m m :=
    (mdl (Function.update n m N) hl hθ hΦ).N_pd.diag_pos
  have hw : tt l θ m ≤ wB (Function.update n m N) hl hθ hΦ m ^ 2 := by
    unfold wB
    rw [Real.sq_sqrt (by positivity), le_div_iff₀ hgap]
    nlinarith [mul_pos hNm ht]
  have hkap : (mdl (Function.update n m N) hl hθ hΦ).N m m * tt l θ m ≤
      kap (Function.update n m N) hl hθ hΦ m m := by
    unfold kap
    rw [abs_of_pos hNm, mul_assoc, ← sq]
    exact mul_le_mul_of_nonneg_left hw hNm.le
  rw [Function.update_self]
  have h1 : tt l θ m * postC n hl hθ hΦ m m m / (1 + tt l θ m * postC n hl hθ hΦ m m m) ≤
      N * ((mdl (Function.update n m N) hl hθ hΦ).N m m * tt l θ m) := by
    rw [N_update_m]
    set P := postC n hl hθ hΦ m m m
    set t := tt l θ m
    rw [show (N : ℝ) * (P / (1 + N * t * P) * t) = N * t * P / (1 + N * t * P) by ring,
      div_le_div_iff₀ (by positivity) hd]
    have : 0 ≤ ((N : ℝ) - 1) * (t * P) := mul_nonneg (by linarith) (by positivity)
    nlinarith
  calc ((N : ℝ) - 1) * _ ≤ ((N : ℝ) - 1) *
        (N * ((mdl (Function.update n m N) hl hθ hΦ).N m m * tt l θ m)) :=
        mul_le_mul_of_nonneg_left h1 (by linarith)
    _ ≤ ((N : ℝ) - 1) * (N * kap (Function.update n m N) hl hθ hΦ m m) :=
        mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hkap (by linarith)) (by linarith)
    _ = _ := by ring

/-- **Theorem (long scales merge other scales).** Any number of factors, any positive-definite
factor covariance, parallel items within factors. If factors `k` and `c` are still correlated given
factor `m` and the items of the remaining factors, then once factor `m` is long enough, merging `k`
and `c` scores strictly higher than the true partition, even with infinite data. -/
theorem long_scale_merges (hn : ∀ b, b ≠ m → 1 ≤ n b) {k c : β} (hkc : k ≠ c) (hkm : k ≠ m)
    (hcm : c ≠ m) (hL : postC n hl hθ hΦ m k c * postC n hl hθ hΦ m m m ≠
      postC n hl hθ hΦ m k m * postC n hl hθ hΦ m m c) :
    ∃ N₀ : ℕ, ∀ N ≥ N₀,
      modQ (net (Function.update n m N) hl hθ hΦ) Sigma.fst <
        modQ (net (Function.update n m N) hl hθ hΦ) (merge Sigma.fst k c) := by
  have hP := postC_pos n hl hθ hΦ m m
  have ht := tt_pos hl hθ m
  set P := postC n hl hθ hΦ m m m with hPdef
  set t := tt l θ m with htdef
  set x := postC n hl hθ hΦ m k m with hx
  set y := postC n hl hθ hΦ m m c with hy
  set z := postC n hl hθ hΦ m k c with hz
  -- the limit coupling
  set L := z - x * y / P with hLdef
  have hL0 : 0 < |L| := by
    rw [abs_pos, hLdef]
    intro h
    apply hL
    field_simp at h
    linarith
  set δ := t * P / (1 + t * P) with hδ
  have hδ0 : 0 < δ := by positivity
  set Ck := ∑ b, cbar n hl hθ hΦ m k b
  set Cc := ∑ b, cbar n hl hθ hΦ m c b
  have hCk : 0 ≤ Ck := sum_nonneg fun b _ => cbar_nonneg n hl hθ hΦ m k b
  have hCc : 0 ≤ Cc := sum_nonneg fun b _ => cbar_nonneg n hl hθ hΦ m c b
  set X := 2 * |x * y| / (P * (t * P) * |L|) with hX
  set Y := 2 * (Ck * Cc) / (|L| * δ) with hY
  have hX0 : 0 ≤ X := by positivity
  have hY0 : 0 ≤ Y := by positivity
  obtain ⟨N₀, hN₀⟩ := exists_nat_gt (X + Y + 1)
  refine ⟨N₀, fun N hN => ?_⟩
  have hNr : X + Y + 1 < N := hN₀.trans_le (by exact_mod_cast hN)
  have hN1' : (1 : ℝ) ≤ N := by linarith
  have hN1 : 1 ≤ N := by exact_mod_cast hN1'
  have hn' : ∀ b, 1 ≤ Function.update n m N b := by
    intro b
    by_cases hb : b = m
    · subst hb; simpa using hN1
    · rw [Function.update_of_ne hb]; exact hn b hb
  have hd : 0 < 1 + N * t * P := by positivity
  have hwk := wB_pos (Function.update n m N) hl hθ hΦ (hn' k)
  have hwc := wB_pos (Function.update n m N) hl hθ hΦ (hn' c)
  have hdk := deg_le n hl hθ hΦ m hN1 hn k
  have hdc := deg_le n hl hθ hΦ m hN1 hn c
  have hdc0 := dF_nonneg (Function.update n m N) hl hθ hΦ (hn' c)
  have hv := vol_ge n hl hθ hΦ m hN1 hn
  -- the coupling of `k` and `c` stays at least `|L| / 2`
  have hcoup : |L| / 2 ≤ |(mdl (Function.update n m N) hl hθ hΦ).N k c| := by
    have e : (mdl (Function.update n m N) hl hθ hΦ).N k c = L + x * y / (P * (1 + N * t * P)) := by
      rw [N_update, ← hPdef, ← htdef, ← hx, ← hy, ← hz, hLdef]
      field_simp
      ring
    have hsmall : |x * y / (P * (1 + N * t * P))| ≤ |L| / 2 := by
      rw [abs_div, abs_of_pos (by positivity : 0 < P * (1 + N * t * P)), div_le_iff₀ (by positivity)]
      have h1 : X * (P * (t * P) * |L|) = 2 * |x * y| := by
        rw [hX]; exact div_mul_cancel₀ _ (by positivity)
      have h2 : X * (P * (t * P) * |L|) ≤ N * (P * (t * P) * |L|) :=
        mul_le_mul_of_nonneg_right (by linarith) (by positivity)
      have h3 : 0 ≤ P * |L| := by positivity
      nlinarith
    rw [e]
    have := abs_sub_abs_le_abs_sub L (-(x * y / (P * (1 + N * t * P))))
    rw [abs_neg, sub_neg_eq_add] at this
    linarith
  rw [net_eq]
  have hvpos : 0 < vF (Function.update n m N) hl hθ hΦ := by
    refine lt_of_lt_of_le (mul_pos ?_ hδ0) hv
    by_contra h
    have hN1e : (N : ℝ) ≤ 1 := by linarith
    linarith
  refine merge_wins (kap_symm _ hl hθ hΦ) (fun b => by rw [sz_fst]; exact hn' b) hvpos hkc ?_
  set wk := wB (Function.update n m N) hl hθ hΦ k
  set wc := wB (Function.update n m N) hl hθ hΦ c
  have hkey : Ck * Cc < |L| / 2 * ((N - 1) * δ) := by
    have h1 : Y * (|L| * δ) = 2 * (Ck * Cc) := by
      rw [hY]; exact div_mul_cancel₀ _ (by positivity)
    have h2 : Y * (|L| * δ) < (N - 1) * (|L| * δ) :=
      mul_lt_mul_of_pos_right (by linarith) (by positivity)
    nlinarith
  calc dF (Function.update n m N) hl hθ hΦ k * dF (Function.update n m N) hl hθ hΦ c
      ≤ (wk * Ck) * (wc * Cc) := mul_le_mul hdk hdc hdc0 (by positivity)
    _ = (wk * wc) * (Ck * Cc) := by ring
    _ < (wk * wc) * (|L| / 2 * ((N - 1) * δ)) := mul_lt_mul_of_pos_left hkey (by positivity)
    _ = (|L| / 2 * (wk * wc)) * ((N - 1) * δ) := by ring
    _ ≤ kap (Function.update n m N) hl hθ hΦ k c * vF (Function.update n m N) hl hθ hΦ := by
        refine mul_le_mul ?_ hv (mul_nonneg (by linarith) hδ0.le) (kap_nonneg _ hl hθ hΦ k c)
        unfold kap
        rw [mul_assoc]
        exact mul_le_mul_of_nonneg_right hcoup (by positivity)

end General

/-! ## Three factors: the condition involves only the factor correlations -/

section Three

variable (n : Fin 3 → ℕ) {l θ : Fin 3 → ℝ} {Φ : Matrix (Fin 3) (Fin 3) ℝ}
  (hl : ∀ b, 0 < l b) (hθ : ∀ b, 0 < θ b) (hΦ : Φ.PosDef)

/-- If factors 0 and 1 have a nonzero partial covariance given factor 2, they stay correlated given
factor 2 and any items of factors 0 and 1. -/
lemma three_cond (h : Φ 0 1 * Φ 2 2 ≠ Φ 0 2 * Φ 2 1) :
    postC n hl hθ hΦ 2 0 1 * postC n hl hθ hΦ 2 2 2 ≠
      postC n hl hθ hΦ 2 0 2 * postC n hl hθ hΦ 2 2 1 := by
  intro hP
  apply h
  set F := mdl (Function.update n 2 0) hl hθ hΦ with hF
  set P := postC n hl hθ hΦ 2 with hPd
  -- `A = Φ⁻¹ + D` has the same `(0, 1)` entry as `Φ⁻¹`
  have hAP : (F.Phi⁻¹ + F.D) * P = 1 := by
    rw [hPd, postC, SSModel.N]
    exact Matrix.mul_nonsing_inv _ F.inner_pd.det_pos.ne'.isUnit
  have e1 := congrFun (congrFun hAP 0) 1
  have e2 := congrFun (congrFun hAP 0) 2
  have hoff : (F.Phi⁻¹ + F.D) 0 1 = Φ⁻¹ 0 1 := by
    simp [SSModel.D, hF, mdl]
  simp only [Matrix.mul_apply, Fin.sum_univ_three, Matrix.one_apply] at e1 e2
  rw [hoff] at e1 e2
  norm_num at e1 e2
  -- the `2 × 2` minor of `P` on `{1, 2}` is positive
  have hPpd : P.PosDef := F.N_pd
  have hminor : 0 < P 1 1 * P 2 2 - P 1 2 * P 2 1 := by
    have hsub := (hPpd.submatrix (e := ![1, 2]) (by decide)).det_pos
    rw [Matrix.det_fin_two] at hsub
    simpa using hsub
  have hq : Φ⁻¹ 0 1 = 0 := by
    have : Φ⁻¹ 0 1 * (P 1 1 * P 2 2 - P 1 2 * P 2 1) = 0 := by
      linear_combination P 2 2 * e1 - P 2 1 * e2 - (F.Phi⁻¹ 0 0 + F.D 0 0) * hP
    exact (mul_eq_zero.1 this).resolve_right hminor.ne'
  have hΦΦ : Φ⁻¹ * Φ = 1 := Matrix.nonsing_inv_mul _ hΦ.det_pos.ne'.isUnit
  have g1 := congrFun (congrFun hΦΦ 0) 1
  have g2 := congrFun (congrFun hΦΦ 0) 2
  simp only [Matrix.mul_apply, Fin.sum_univ_three, Matrix.one_apply] at g1 g2
  rw [hq] at g1 g2
  norm_num at g1 g2
  have h00 : 0 < Φ⁻¹ 0 0 := hΦ.inv.diag_pos
  have : Φ⁻¹ 0 0 * (Φ 0 1 * Φ 2 2 - Φ 0 2 * Φ 2 1) = 0 := by
    linear_combination Φ 2 2 * g1 - Φ 2 1 * g2
  linarith [(mul_eq_zero.1 this).resolve_left h00.ne']

/-- **Theorem (three factors).** Fix two scales. If their factors have a nonzero partial correlation
given a third factor, then once the third scale is long enough, modularity prefers to merge the first
two, whatever the item qualities. -/
theorem three_factors (h0 : 1 ≤ n 0) (h1 : 1 ≤ n 1) (h : Φ 0 1 * Φ 2 2 ≠ Φ 0 2 * Φ 2 1) :
    ∃ N₀ : ℕ, ∀ N ≥ N₀,
      modQ (net (Function.update n 2 N) hl hθ hΦ) Sigma.fst <
        modQ (net (Function.update n 2 N) hl hθ hΦ) (merge Sigma.fst 0 1) := by
  refine long_scale_merges n hl hθ hΦ 2 (fun b hb => ?_) (by decide) (by decide) (by decide)
    (three_cond n hl hθ hΦ h)
  fin_cases b
  · exact h0
  · exact h1
  · exact absurd rfl hb

end Three

end EGAM

#print axioms EGAM.long_scale_merges
#print axioms EGAM.three_factors
