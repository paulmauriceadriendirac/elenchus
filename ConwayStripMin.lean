import ConwaySoldiers

/-!
# Conway's Soldiers on a 3-wide board: the middle column is a dead end, and row 3 needs exactly 10

On the board of width 3 (columns 0, 1, 2):

* `middle_dead_end`: no soldier ever reaches row 2 in the middle column, whatever the army size.
  Nothing can jump sideways *into* column 1, so a Conway weight living on column 1 alone never
  increases.
* `nine_fail`: no army of at most 9 soldiers reaches row 3. In the edge columns, the total Conway
  weight of any 9 cells is at most `ω³ + 2ω⁴ + 3ω⁵ + 3ω⁶ = 9 - 13ω < 1`.
* `min_army_width3_row3`: 10 soldiers suffice (the explicit play of `reach_3_3`), so the minimum
  army reaching row 3 on a 3-wide board is exactly 10, compared with 8 on the unbounded board.
-/

open Finset

set_option linter.unusedSectionVars false
set_option linter.deprecated false
set_option linter.unusedSimpArgs false

namespace ConwaySoldiers

/-! ## The middle column -/

/-- On the 3-wide board, the column-1 weight obeys the jump inequality: sideways jumps can only
land in columns 0 or 2. -/
lemma cw_jump_mid (c a v : Pos) (hc : c.1 = 1) (hv : v ∈ dirs) (ha : InStrip 3 a)
    (hb : InStrip 3 (a + v + v)) : cw c (a + v + v) ≤ cw c a + cw c (a + v) := by
  simp only [dirs, Finset.mem_insert, Finset.mem_singleton] at hv
  have hz := add_nonneg (cw_nonneg c a) (cw_nonneg c (a + v))
  rcases hv with rfl | rfl | rfl | rfl
  · have hne : (a + (1, 0) + (1, 0)).1 ≠ c.1 := by
      simp only [InStrip, Prod.fst_add] at ha hb ⊢; push_cast at ha hb; omega
    have h0 : cw c (a + (1, 0) + (1, 0)) = 0 := by unfold cw; rw [if_neg hne]
    rw [h0]; exact hz
  · have hne : (a + (-1, 0) + (-1, 0)).1 ≠ c.1 := by
      simp only [InStrip, Prod.fst_add] at ha hb ⊢; push_cast at ha hb; omega
    have h0 : cw c (a + (-1, 0) + (-1, 0)) = 0 := by unfold cw; rw [if_neg hne]
    rw [h0]; exact hz
  · unfold cw
    simp only [Prod.fst_add, Prod.snd_add, add_zero]
    split_ifs
    · exact pow_step _ _ _ (by omega) (by omega)
    · simp
  · unfold cw
    simp only [Prod.fst_add, Prod.snd_add, add_zero]
    split_ifs
    · exact pow_step _ _ _ (by omega) (by omega)
    · simp

lemma CW_reach_mid (c : Pos) (hc : c.1 = 1) {S₀ S : Finset Pos}
    (h0 : ∀ p ∈ S₀, InStrip 3 p) (h : Relation.ReflTransGen (StripJump 3) S₀ S) :
    (∀ p ∈ S, InStrip 3 p) ∧ CW c S ≤ CW c S₀ := by
  induction h with
  | refl => exact ⟨h0, le_rfl⟩
  | tail _ hj ih =>
    obtain ⟨hstrip, hle⟩ := ih
    obtain ⟨hjump, hT⟩ := hj
    refine ⟨hT, le_trans ?_ hle⟩
    rcases hjump with ⟨a, v, hv, ha, hc', hb⟩
    exact sum_jump_le (cw c) hv ha hc' hb
      (cw_jump_mid c a v hc hv (hstrip a ha) (hT _ (Finset.mem_insert_self _ _)))

/-- **The middle column is a dead end.** On the 3-wide board, no soldier ever reaches row 2 in
column 1, whatever the size of the army. -/
theorem middle_dead_end (S₀ : Finset Pos) (hS₀ : ∀ p ∈ S₀, InStrip 3 p ∧ p.2 ≤ 0)
    (S : Finset Pos) (hS : Relation.ReflTransGen (StripJump 3) S₀ S) :
    ∀ p ∈ S, p.1 = 1 → p.2 < 2 := by
  intro c hc hc1
  by_contra hrow'
  have hrow : 2 ≤ c.2 := not_lt.mp hrow'
  have h1 : CW c S < 1 :=
    (CW_reach_mid c hc1 (fun p hp => (hS₀ p hp).1) hS).2.trans_lt
      (CW_initial c hrow S₀ fun p hp => (hS₀ p hp).2)
  have h2 : cw c c ≤ CW c S := Finset.single_le_sum (fun p _ => cw_nonneg c p) hc
  have h3 : cw c c = 1 := by simp [cw]
  linarith

/-! ## The edge columns: a threshold bound -/

lemma ω_pow3 : ω ^ 3 = 2 * ω - 1 := by linear_combination (ω - 1) * ω_sq_add
lemma ω_pow4 : ω ^ 4 = 2 - 3 * ω := by linear_combination (ω ^ 2 - ω + 2) * ω_sq_add
lemma ω_pow5 : ω ^ 5 = 5 * ω - 3 := by linear_combination (ω ^ 3 - ω ^ 2 + 2 * ω - 3) * ω_sq_add
lemma ω_pow6 : ω ^ 6 = 5 - 8 * ω := by
  linear_combination (ω ^ 4 - ω ^ 3 + 2 * ω ^ 2 - 3 * ω + 5) * ω_sq_add

lemma ω_gt : (8 : ℝ) / 13 < ω := by
  have h := sqrt5_sq
  have h0 := Real.sqrt_nonneg 5
  unfold ω
  nlinarith

/-- **Threshold bound.** If every cell outside a finite set `T` weighs at most `τ`, and every cell
of `T` weighs at least `τ`, then any `k` cells weigh at most `k τ + ∑_{T} (w - τ)`. -/
lemma threshold_bound (f : Pos → ℝ) (τ : ℝ) (T S : Finset Pos) (k : ℕ) (hk : S.card ≤ k)
    (hτ : 0 ≤ τ) (hout : ∀ p ∈ S, p ∉ T → f p ≤ τ) (hin : ∀ p ∈ T, τ ≤ f p) :
    ∑ p ∈ S, f p ≤ k * τ + ∑ p ∈ T, (f p - τ) := by
  have h1 : ∀ p ∈ S, f p ≤ τ + (if p ∈ T then f p - τ else 0) := by
    intro p hp
    split_ifs with hpT
    · linarith
    · linarith [hout p hp hpT]
  calc ∑ p ∈ S, f p ≤ ∑ p ∈ S, (τ + (if p ∈ T then f p - τ else 0)) := sum_le_sum h1
    _ = S.card * τ + ∑ p ∈ S ∩ T, (f p - τ) := by
        rw [sum_add_distrib, sum_const, nsmul_eq_mul, ← sum_filter, filter_mem_eq_inter]
    _ ≤ k * τ + ∑ p ∈ T, (f p - τ) :=
        add_le_add (mul_le_mul_of_nonneg_right (by exact_mod_cast hk) hτ)
          (sum_le_sum_of_subset_of_nonneg inter_subset_right
            (fun p hp _ => by linarith [hin p hp]))

lemma reduce_row3 (c : Pos) (hc2 : 3 ≤ c.2) (S : Finset Pos) (hS : ∀ p ∈ S, p.2 ≤ 0) :
    W c S ≤ W (c.1, 3) S := by
  refine sum_le_sum fun p hp => ?_
  have hp2 := hS p hp
  unfold w
  apply pow_le_pow_of_le_one ω_pos.le ω_lt_one.le
  simp only [mdist]
  omega

lemma ω_nine : ω ^ 3 + 2 * ω ^ 4 + 3 * ω ^ 5 + 3 * ω ^ 6 < 1 := by
  have h8 := ω_gt
  rw [ω_pow3, ω_pow4, ω_pow5, ω_pow6]
  linarith

/-- Any `≤ 9` cells of the 3-wide half-plane weigh `< 1` against a target in column 0 on row
`≥ 3`. -/
lemma nine_cells_col0 (c : Pos) (hc1 : c.1 = 0) (hc2 : 3 ≤ c.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 3 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 9) : W c S < 1 := by
  have hω := ω_pos
  have hω1 := ω_lt_one
  have hmono := reduce_row3 c hc2 S (fun p hp => (hS p hp).2)
  set T : Finset Pos := {(0, 0), (1, 0), (0, -1), (2, 0), (1, -1), (0, -2)} with hTdef
  have hout : ∀ p ∈ S, p ∉ T → w (c.1, 3) p ≤ ω ^ 6 := by
    intro p hp hpT
    obtain ⟨⟨h0, h3⟩, hp2⟩ := hS p hp
    push_cast at h3
    unfold w
    apply pow_le_pow_of_le_one hω.le hω1.le
    simp only [hTdef, Finset.mem_insert, Finset.mem_singleton, not_or, Prod.ext_iff] at hpT
    simp only [mdist, hc1]
    interval_cases h : p.1 <;> omega
  have hin : ∀ p ∈ T, ω ^ 6 ≤ w (c.1, 3) p := by
    intro p hpT
    unfold w
    apply pow_le_pow_of_le_one hω.le hω1.le
    simp only [hTdef, Finset.mem_insert, Finset.mem_singleton] at hpT
    rcases hpT with rfl | rfl | rfl | rfl | rfl | rfl <;> (simp only [mdist, hc1]; omega)
  have hT : ∑ p ∈ T, (w (c.1, 3) p - ω ^ 6) = ω ^ 3 + 2 * ω ^ 4 + 3 * ω ^ 5 - 6 * ω ^ 6 := by
    rw [hTdef]
    simp [Finset.sum_insert, w, mdist, hc1]
    ring
  have hb := threshold_bound (w (c.1, 3)) (ω ^ 6) T S 9 hcard (by positivity) hout hin
  rw [hT] at hb
  have := ω_nine
  unfold W at hmono ⊢
  push_cast at hb
  linarith

/-- The same in column 2. -/
lemma nine_cells_col2 (c : Pos) (hc1 : c.1 = 2) (hc2 : 3 ≤ c.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 3 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 9) : W c S < 1 := by
  have hω := ω_pos
  have hω1 := ω_lt_one
  have hmono := reduce_row3 c hc2 S (fun p hp => (hS p hp).2)
  set T : Finset Pos := {(2, 0), (1, 0), (2, -1), (0, 0), (1, -1), (2, -2)} with hTdef
  have hout : ∀ p ∈ S, p ∉ T → w (c.1, 3) p ≤ ω ^ 6 := by
    intro p hp hpT
    obtain ⟨⟨h0, h3⟩, hp2⟩ := hS p hp
    push_cast at h3
    unfold w
    apply pow_le_pow_of_le_one hω.le hω1.le
    simp only [hTdef, Finset.mem_insert, Finset.mem_singleton, not_or, Prod.ext_iff] at hpT
    simp only [mdist, hc1]
    interval_cases h : p.1 <;> omega
  have hin : ∀ p ∈ T, ω ^ 6 ≤ w (c.1, 3) p := by
    intro p hpT
    unfold w
    apply pow_le_pow_of_le_one hω.le hω1.le
    simp only [hTdef, Finset.mem_insert, Finset.mem_singleton] at hpT
    rcases hpT with rfl | rfl | rfl | rfl | rfl | rfl <;> (simp only [mdist, hc1]; omega)
  have hT : ∑ p ∈ T, (w (c.1, 3) p - ω ^ 6) = ω ^ 3 + 2 * ω ^ 4 + 3 * ω ^ 5 - 6 * ω ^ 6 := by
    rw [hTdef]
    simp [Finset.sum_insert, w, mdist, hc1]
    ring
  have hb := threshold_bound (w (c.1, 3)) (ω ^ 6) T S 9 hcard (by positivity) hout hin
  rw [hT] at hb
  have := ω_nine
  unfold W at hmono ⊢
  push_cast at hb
  linarith

/-- Soldiers stay on the board. -/
lemma strip_invariant {w : ℕ} {S₀ S : Finset Pos} (h0 : ∀ p ∈ S₀, InStrip w p)
    (h : Relation.ReflTransGen (StripJump w) S₀ S) : ∀ p ∈ S, InStrip w p := by
  induction h with
  | refl => exact h0
  | tail _ hj _ => exact hj.2

/-- **At most 9 soldiers cannot reach row 3 on the 3-wide board.** -/
theorem nine_fail (S₀ : Finset Pos) (hS₀ : ∀ p ∈ S₀, InStrip 3 p ∧ p.2 ≤ 0)
    (hcard : S₀.card ≤ 9) (S : Finset Pos) (hS : Relation.ReflTransGen (StripJump 3) S₀ S) :
    ∀ p ∈ S, p.2 < 3 := by
  intro c hc
  by_contra hrow'
  have hrow : 3 ≤ c.2 := not_lt.mp hrow'
  have hstrip := strip_invariant (fun p hp => (hS₀ p hp).1) hS c hc
  obtain ⟨h0, h3⟩ := hstrip
  push_cast at h3
  rcases (show c.1 = 0 ∨ c.1 = 1 ∨ c.1 = 2 by omega) with h | h | h
  · have h1 : W c S < 1 := (W_reach c (rtg_mono hS fun _ _ hj => hj.1)).trans_lt
      (nine_cells_col0 c h hrow S₀ hS₀ hcard)
    have h2 : w c c ≤ W c S := Finset.single_le_sum (fun p _ => w_nonneg c p) hc
    have : w c c = 1 := by simp [w, mdist]
    linarith
  · have := middle_dead_end S₀ hS₀ S hS c hc h
    omega
  · have h1 : W c S < 1 := (W_reach c (rtg_mono hS fun _ _ hj => hj.1)).trans_lt
      (nine_cells_col2 c h hrow S₀ hS₀ hcard)
    have h2 : w c c ≤ W c S := Finset.single_le_sum (fun p _ => w_nonneg c p) hc
    have : w c c = 1 := by simp [w, mdist]
    linarith

/-- **Theorem.** On the 3-wide board, the smallest army that can reach row 3 has exactly 10
soldiers. -/
theorem min_army_width3_row3 :
    (∃ S₀ S : Finset Pos, S₀.card = 10 ∧ (∀ p ∈ S₀, InStrip 3 p ∧ p.2 ≤ 0) ∧
        Relation.ReflTransGen (StripJump 3) S₀ S ∧ ∃ p ∈ S, 3 ≤ p.2) ∧
      ∀ S₀ S : Finset Pos, (∀ p ∈ S₀, InStrip 3 p ∧ p.2 ≤ 0) → S₀.card ≤ 9 →
        Relation.ReflTransGen (StripJump 3) S₀ S → ∀ p ∈ S, p.2 < 3 := by
  refine ⟨⟨army3, {(0, 3)}, by decide, by decide,
    runOn_sound 3 play3 army3 _ (fun p hp => ((by decide : ∀ p ∈ army3, InStrip 3 p) p hp))
      (by decide), (0, 3), by decide, by norm_num⟩, fun S₀ S h0 hc hS => nine_fail S₀ h0 hc S hS⟩


/-! ## Width 4: still 10

On the 4-wide board Conway's weight alone does not rule out 8 or 9 soldiers for an inner
target. A column-weighted pagoda function does: `g(x) · ω^{|y − r|}` with column weights
`(0, 1, ½, ½)` for a target in column 1. -/

/-- Column-weighted Conway function `g(p.1) · ω^{|p.2 − c.2|}`. -/
noncomputable def gw (g : ℤ → ℝ) (c p : Pos) : ℝ := g p.1 * ω ^ (p.2 - c.2).natAbs

noncomputable def GW (g : ℤ → ℝ) (c : Pos) (S : Finset Pos) : ℝ := ∑ p ∈ S, gw g c p

/-- Conditions making `gw g` a pagoda function on the 4-wide board: nonnegative column weights
and the four sideways-jump inequalities. -/
structure Pagoda4 (g : ℤ → ℝ) : Prop where
  nonneg : ∀ x, 0 ≤ g x
  r0 : g 2 ≤ g 0 + g 1
  r1 : g 3 ≤ g 1 + g 2
  l2 : g 0 ≤ g 2 + g 1
  l3 : g 1 ≤ g 3 + g 2

lemma gw_nonneg {g : ℤ → ℝ} (hg : Pagoda4 g) (c p : Pos) : 0 ≤ gw g c p :=
  mul_nonneg (hg.nonneg _) (pow_nonneg ω_pos.le _)

lemma gw_jump {g : ℤ → ℝ} (hg : Pagoda4 g) (c a v : Pos) (hv : v ∈ dirs) (ha : InStrip 4 a)
    (hb : InStrip 4 (a + v + v)) : gw g c (a + v + v) ≤ gw g c a + gw g c (a + v) := by
  simp only [dirs, Finset.mem_insert, Finset.mem_singleton] at hv
  have hX : 0 ≤ ω ^ (a.2 - c.2).natAbs := pow_nonneg ω_pos.le _
  rcases hv with rfl | rfl | rfl | rfl
  · simp only [InStrip, Prod.fst_add] at ha hb
    push_cast at ha hb
    unfold gw
    simp only [Prod.fst_add, Prod.snd_add, add_zero]
    rcases (show a.1 = 0 ∨ a.1 = 1 by omega) with h | h
    · rw [h]; norm_num
      have := mul_le_mul_of_nonneg_right hg.r0 hX; linarith
    · rw [h]; norm_num
      have := mul_le_mul_of_nonneg_right hg.r1 hX; linarith
  · simp only [InStrip, Prod.fst_add] at ha hb
    push_cast at ha hb
    unfold gw
    simp only [Prod.fst_add, Prod.snd_add, add_zero]
    rcases (show a.1 = 2 ∨ a.1 = 3 by omega) with h | h
    · rw [h]; norm_num
      have := mul_le_mul_of_nonneg_right hg.l2 hX; linarith
    · rw [h]; norm_num
      have := mul_le_mul_of_nonneg_right hg.l3 hX; linarith
  · unfold gw
    simp only [Prod.fst_add, Prod.snd_add, add_zero]
    have h := pow_step (a.2 - c.2).natAbs (a.2 + 1 - c.2).natAbs (a.2 + 1 + 1 - c.2).natAbs
      (by omega) (by omega)
    have := mul_le_mul_of_nonneg_left h (hg.nonneg a.1)
    linarith
  · unfold gw
    simp only [Prod.fst_add, Prod.snd_add, add_zero]
    have h := pow_step (a.2 - c.2).natAbs (a.2 + -1 - c.2).natAbs (a.2 + -1 + -1 - c.2).natAbs
      (by omega) (by omega)
    have := mul_le_mul_of_nonneg_left h (hg.nonneg a.1)
    linarith

lemma GW_reach {g : ℤ → ℝ} (hg : Pagoda4 g) (c : Pos) {S₀ S : Finset Pos}
    (h0 : ∀ p ∈ S₀, InStrip 4 p) (h : Relation.ReflTransGen (StripJump 4) S₀ S) :
    GW g c S ≤ GW g c S₀ := by
  induction h with
  | refl => exact le_rfl
  | tail hrest hj ih =>
    obtain ⟨hjump, hT⟩ := hj
    refine le_trans ?_ ih
    have hstrip := strip_invariant h0 hrest
    rcases hjump with ⟨a, v, hv, ha, hc', hb⟩
    exact sum_jump_le (gw g c) hv ha hc' hb
      (gw_jump hg c a v hv (hstrip a ha) (hT _ (Finset.mem_insert_self _ _)))

/-- Column weights `(0, 1, ½, ½)`, for a target in column 1. -/
noncomputable def g41 (x : ℤ) : ℝ :=
  if x = 1 then 1 else if x = 2 then 1 / 2 else if x = 3 then 1 / 2 else 0

/-- The mirror image `(½, ½, 1, 0)`, for a target in column 2. -/
noncomputable def g42 (x : ℤ) : ℝ := g41 (3 - x)

lemma g41_pagoda : Pagoda4 g41 where
  nonneg x := by unfold g41; split_ifs <;> norm_num
  r0 := by norm_num [g41]
  r1 := by norm_num [g41]
  l2 := by norm_num [g41]
  l3 := by norm_num [g41]

lemma g42_pagoda : Pagoda4 g42 where
  nonneg x := g41_pagoda.nonneg _
  r0 := by norm_num [g42, g41]
  r1 := by norm_num [g42, g41]
  l2 := by norm_num [g42, g41]
  l3 := by norm_num [g42, g41]

lemma ω_ten : 2 * ω ^ 3 + 2 * ω ^ 4 + 2 * ω ^ 5 + ω ^ 6 = 1 := by
  rw [ω_pow3, ω_pow4, ω_pow5, ω_pow6]; ring

lemma ω_half : ω ^ 7 ≤ ω ^ 5 / 2 ∧ ω ^ 5 / 2 ≤ ω ^ 6 := by
  have h8 := ω_gt
  have h5 : 0 < ω ^ 5 := pow_pos ω_pos 5
  have e7 : ω ^ 7 = ω ^ 5 * (1 - ω) := by linear_combination ω ^ 5 * ω_sq_add
  have e6 : ω ^ 6 = ω ^ 5 * ω := by ring
  constructor
  · rw [e7]; nlinarith
  · rw [e6]; nlinarith

/-- Any `≤ 9` cells of the 4-wide half-plane have column-weighted pagoda value `< 1`, for either
inner target column (the weights `g` below are `g41` or `g42`, whose values agree up to the
mirror `x ↦ 3 - x`). -/
lemma nine_cells_inner (g : ℤ → ℝ) (hg : Pagoda4 g) (T : Finset Pos)
    (hT : ∑ p ∈ T, (gw g ((0 : ℤ), (3 : ℤ)) p - ω ^ 5 / 2) = 1 - 10 * (ω ^ 5 / 2))
    (hout : ∀ p : Pos, InStrip 4 p → p.2 ≤ 0 → p ∉ T → gw g ((0 : ℤ), (3 : ℤ)) p ≤ ω ^ 5 / 2)
    (hin : ∀ p ∈ T, ω ^ 5 / 2 ≤ gw g ((0 : ℤ), (3 : ℤ)) p)
    (c : Pos) (hc2 : 3 ≤ c.2) (S : Finset Pos) (hS : ∀ p ∈ S, InStrip 4 p ∧ p.2 ≤ 0)
    (hcard : S.card ≤ 9) : GW g c S < 1 := by
  have hmono : GW g c S ≤ ∑ p ∈ S, gw g ((0 : ℤ), (3 : ℤ)) p := by
    refine sum_le_sum fun p hp => ?_
    have hp2 := (hS p hp).2
    unfold gw
    refine mul_le_mul_of_nonneg_left ?_ (hg.nonneg _)
    apply pow_le_pow_of_le_one ω_pos.le ω_lt_one.le
    omega
  have hb := threshold_bound (gw g ((0 : ℤ), (3 : ℤ))) (ω ^ 5 / 2) T S 9 hcard
    (by have := pow_pos ω_pos 5; positivity)
    (fun p hp hpT => hout p (hS p hp).1 (hS p hp).2 hpT) hin
  rw [hT] at hb
  have := pow_pos ω_pos 5
  unfold GW at hmono ⊢
  push_cast at hb
  linarith

lemma nine_cells_col1_w4 (c : Pos) (hc2 : 3 ≤ c.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 4 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 9) : GW g41 c S < 1 := by
  have hh := ω_half
  have h5 := pow_pos ω_pos 5
  refine nine_cells_inner g41 g41_pagoda
    {(1, 0), (1, -1), (1, -2), (1, -3), (2, 0), (2, -1), (2, -2), (3, 0), (3, -1), (3, -2)}
    ?_ ?_ ?_ c hc2 S hS hcard
  · simp [Finset.sum_insert, gw, g41]
    linear_combination ω_ten
  · intro p hp hp2 hpT
    obtain ⟨h0, h3⟩ := hp
    push_cast at h3
    simp only [Finset.mem_insert, Finset.mem_singleton, not_or, Prod.ext_iff] at hpT
    unfold gw g41
    interval_cases h : p.1
    · simp; positivity
    · simp only [ite_true, one_mul]
      calc ω ^ (p.2 - 3).natAbs ≤ ω ^ 7 :=
            pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by omega)
        _ ≤ ω ^ 5 / 2 := hh.1
    · norm_num
      have : ω ^ (p.2 - 3).natAbs ≤ ω ^ 6 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by omega)
      have h6 : ω ^ 6 ≤ ω ^ 5 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by norm_num)
      linarith
    · norm_num
      have : ω ^ (p.2 - 3).natAbs ≤ ω ^ 6 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by omega)
      have h6 : ω ^ 6 ≤ ω ^ 5 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by norm_num)
      linarith
  · intro p hpT
    simp only [Finset.mem_insert, Finset.mem_singleton] at hpT
    have h3 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by norm_num : 3 ≤ 5)
    have h4 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by norm_num : 4 ≤ 5)
    have h6 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by norm_num : 4 ≤ 6)
    rcases hpT with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
      norm_num [gw, g41] <;> linarith [hh.2]

lemma nine_cells_col2_w4 (c : Pos) (hc2 : 3 ≤ c.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 4 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 9) : GW g42 c S < 1 := by
  have hh := ω_half
  have h5 := pow_pos ω_pos 5
  refine nine_cells_inner g42 g42_pagoda
    {(2, 0), (2, -1), (2, -2), (2, -3), (1, 0), (1, -1), (1, -2), (0, 0), (0, -1), (0, -2)}
    ?_ ?_ ?_ c hc2 S hS hcard
  · simp [Finset.sum_insert, gw, g42, g41]
    linear_combination ω_ten
  · intro p hp hp2 hpT
    obtain ⟨h0, h3⟩ := hp
    push_cast at h3
    simp only [Finset.mem_insert, Finset.mem_singleton, not_or, Prod.ext_iff] at hpT
    unfold gw g42 g41
    interval_cases h : p.1
    · norm_num
      have : ω ^ (p.2 - 3).natAbs ≤ ω ^ 6 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by omega)
      have h6 : ω ^ 6 ≤ ω ^ 5 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by norm_num)
      linarith
    · norm_num
      have : ω ^ (p.2 - 3).natAbs ≤ ω ^ 6 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by omega)
      have h6 : ω ^ 6 ≤ ω ^ 5 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by norm_num)
      linarith
    · norm_num
      calc ω ^ (p.2 - 3).natAbs ≤ ω ^ 7 :=
            pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by omega)
        _ ≤ ω ^ 5 / 2 := hh.1
    · simp; positivity
  · intro p hpT
    simp only [Finset.mem_insert, Finset.mem_singleton] at hpT
    have h3 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by norm_num : 3 ≤ 5)
    have h4 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by norm_num : 4 ≤ 5)
    have h6 := pow_le_pow_of_le_one ω_pos.le ω_lt_one.le (by norm_num : 4 ≤ 6)
    rcases hpT with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
      norm_num [gw, g42, g41] <;> linarith [hh.2]

/-- Plain Conway weight, edge column 0 of the 4-wide board. -/
lemma nine_cells_col0_w4 (c : Pos) (hc1 : c.1 = 0) (hc2 : 3 ≤ c.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 4 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 9) : W c S < 1 := by
  have hω := ω_pos
  have hω1 := ω_lt_one
  have hmono := reduce_row3 c hc2 S (fun p hp => (hS p hp).2)
  set T : Finset Pos := {(0, 0), (1, 0), (0, -1), (2, 0), (1, -1), (0, -2)} with hTdef
  have hout : ∀ p ∈ S, p ∉ T → w (c.1, 3) p ≤ ω ^ 6 := by
    intro p hp hpT
    obtain ⟨⟨h0, h3⟩, hp2⟩ := hS p hp
    push_cast at h3
    unfold w
    apply pow_le_pow_of_le_one hω.le hω1.le
    simp only [hTdef, Finset.mem_insert, Finset.mem_singleton, not_or, Prod.ext_iff] at hpT
    simp only [mdist, hc1]
    interval_cases h : p.1 <;> omega
  have hin : ∀ p ∈ T, ω ^ 6 ≤ w (c.1, 3) p := by
    intro p hpT
    unfold w
    apply pow_le_pow_of_le_one hω.le hω1.le
    simp only [hTdef, Finset.mem_insert, Finset.mem_singleton] at hpT
    rcases hpT with rfl | rfl | rfl | rfl | rfl | rfl <;> (simp only [mdist, hc1]; omega)
  have hT : ∑ p ∈ T, (w (c.1, 3) p - ω ^ 6) = ω ^ 3 + 2 * ω ^ 4 + 3 * ω ^ 5 - 6 * ω ^ 6 := by
    rw [hTdef]
    simp [Finset.sum_insert, w, mdist, hc1]
    ring
  have hb := threshold_bound (w (c.1, 3)) (ω ^ 6) T S 9 hcard (by positivity) hout hin
  rw [hT] at hb
  have := ω_nine
  unfold W at hmono ⊢
  push_cast at hb
  linarith

/-- Plain Conway weight, edge column 3 of the 4-wide board. -/
lemma nine_cells_col3_w4 (c : Pos) (hc1 : c.1 = 3) (hc2 : 3 ≤ c.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 4 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 9) : W c S < 1 := by
  have hω := ω_pos
  have hω1 := ω_lt_one
  have hmono := reduce_row3 c hc2 S (fun p hp => (hS p hp).2)
  set T : Finset Pos := {(3, 0), (2, 0), (3, -1), (1, 0), (2, -1), (3, -2)} with hTdef
  have hout : ∀ p ∈ S, p ∉ T → w (c.1, 3) p ≤ ω ^ 6 := by
    intro p hp hpT
    obtain ⟨⟨h0, h3⟩, hp2⟩ := hS p hp
    push_cast at h3
    unfold w
    apply pow_le_pow_of_le_one hω.le hω1.le
    simp only [hTdef, Finset.mem_insert, Finset.mem_singleton, not_or, Prod.ext_iff] at hpT
    simp only [mdist, hc1]
    interval_cases h : p.1 <;> omega
  have hin : ∀ p ∈ T, ω ^ 6 ≤ w (c.1, 3) p := by
    intro p hpT
    unfold w
    apply pow_le_pow_of_le_one hω.le hω1.le
    simp only [hTdef, Finset.mem_insert, Finset.mem_singleton] at hpT
    rcases hpT with rfl | rfl | rfl | rfl | rfl | rfl <;> (simp only [mdist, hc1]; omega)
  have hT : ∑ p ∈ T, (w (c.1, 3) p - ω ^ 6) = ω ^ 3 + 2 * ω ^ 4 + 3 * ω ^ 5 - 6 * ω ^ 6 := by
    rw [hTdef]
    simp [Finset.sum_insert, w, mdist, hc1]
    ring
  have hb := threshold_bound (w (c.1, 3)) (ω ^ 6) T S 9 hcard (by positivity) hout hin
  rw [hT] at hb
  have := ω_nine
  unfold W at hmono ⊢
  push_cast at hb
  linarith

/-- **At most 9 soldiers cannot reach row 3 on the 4-wide board.** -/
theorem nine_fail_w4 (S₀ : Finset Pos) (hS₀ : ∀ p ∈ S₀, InStrip 4 p ∧ p.2 ≤ 0)
    (hcard : S₀.card ≤ 9) (S : Finset Pos) (hS : Relation.ReflTransGen (StripJump 4) S₀ S) :
    ∀ p ∈ S, p.2 < 3 := by
  intro c hc
  by_contra hrow'
  have hrow : 3 ≤ c.2 := not_lt.mp hrow'
  have h0 : ∀ p ∈ S₀, InStrip 4 p := fun p hp => (hS₀ p hp).1
  obtain ⟨hc0, hc3⟩ := strip_invariant h0 hS c hc
  push_cast at hc3
  have hplane : Relation.ReflTransGen Jump S₀ S := rtg_mono hS fun _ _ hj => hj.1
  have hW : ∀ q : Pos, q ∈ S → (W c S < 1 → False) := fun q _ h1 => by
    have h2 : w c c ≤ W c S := Finset.single_le_sum (fun p _ => w_nonneg c p) hc
    have : w c c = 1 := by simp [w, mdist]
    linarith
  rcases (show c.1 = 0 ∨ c.1 = 1 ∨ c.1 = 2 ∨ c.1 = 3 by omega) with h | h | h | h
  · exact hW c hc ((W_reach c hplane).trans_lt (nine_cells_col0_w4 c h hrow S₀ hS₀ hcard))
  · have h1 := (GW_reach g41_pagoda c h0 hS).trans_lt (nine_cells_col1_w4 c hrow S₀ hS₀ hcard)
    have h2 : gw g41 c c ≤ GW g41 c S :=
      Finset.single_le_sum (fun p _ => gw_nonneg g41_pagoda c p) hc
    have h3 : gw g41 c c = 1 := by simp [gw, g41, h]
    linarith
  · have h1 := (GW_reach g42_pagoda c h0 hS).trans_lt (nine_cells_col2_w4 c hrow S₀ hS₀ hcard)
    have h2 : gw g42 c c ≤ GW g42 c S :=
      Finset.single_le_sum (fun p _ => gw_nonneg g42_pagoda c p) hc
    have h3 : gw g42 c c = 1 := by simp [gw, g42, g41, h]
    linarith
  · exact hW c hc ((W_reach c hplane).trans_lt (nine_cells_col3_w4 c h hrow S₀ hS₀ hcard))

/-- **Theorem.** On the 4-wide board, too, the smallest army that can reach row 3 has exactly
10 soldiers, although Conway's weight alone would allow 8. -/
theorem min_army_width4_row3 :
    (∃ S₀ S : Finset Pos, S₀.card = 10 ∧ (∀ p ∈ S₀, InStrip 4 p ∧ p.2 ≤ 0) ∧
        Relation.ReflTransGen (StripJump 4) S₀ S ∧ ∃ p ∈ S, 3 ≤ p.2) ∧
      ∀ S₀ S : Finset Pos, (∀ p ∈ S₀, InStrip 4 p ∧ p.2 ≤ 0) → S₀.card ≤ 9 →
        Relation.ReflTransGen (StripJump 4) S₀ S → ∀ p ∈ S, p.2 < 3 := by
  refine ⟨⟨army3, {(0, 3)}, by decide, by decide,
    runOn_sound 4 play3 army3 _ (fun p hp => ((by decide : ∀ p ∈ army3, InStrip 4 p) p hp))
      (by decide), (0, 3), by decide, by norm_num⟩, fun S₀ S h0 hc hS => nine_fail_w4 S₀ h0 hc S hS⟩

/-- Conway's weight alone allows 8 soldiers against the target `(1, 3)` on the 4-wide board: the
8 nearest cells weigh more than 1. -/
lemma conway_weight_allows_eight :
    1 < W (1, 3) {(1, 0), (0, 0), (2, 0), (1, -1), (3, 0), (0, -1), (2, -1), (1, -2)} := by
  have h8 := ω_gt
  have h1 := ω_lt_one
  simp [W, Finset.sum_insert, w, mdist]
  rw [ω_pow3, ω_pow4, ω_pow5]
  nlinarith

end ConwaySoldiers

#print axioms ConwaySoldiers.middle_dead_end
#print axioms ConwaySoldiers.nine_fail
#print axioms ConwaySoldiers.min_army_width3_row3
#print axioms ConwaySoldiers.min_army_width4_row3
#print axioms ConwaySoldiers.conway_weight_allows_eight
