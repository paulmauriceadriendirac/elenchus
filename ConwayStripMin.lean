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

end ConwaySoldiers

#print axioms ConwaySoldiers.middle_dead_end
#print axioms ConwaySoldiers.nine_fail
#print axioms ConwaySoldiers.min_army_width3_row3
