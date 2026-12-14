import ConwayStripMin

/-!
# Conway's Soldiers on narrow boards: the smallest armies

On the board of width `w` the highest reachable row is `1, 1, 3, 3, 4, 4, …`
(`strip_soldiers`). This file determines the smallest army that reaches that row, for
`w ≤ 8` (`min_army_table`):

| width          | 1 | 2 | 3  | 4  | 5  | 6  | 7  | 8  |
|----------------|---|---|----|----|----|----|----|----|
| highest row    | 1 | 1 | 3  | 3  | 4  | 4  | 4  | 4  |
| smallest army  | 2 | 2 | 10 | 10 | 21 | 21 | 20 | 20 |

On the unbounded board the numbers are 8 for row 3 and 20 for row 4. Widths 5 and 6 cost one
extra soldier. Width 7 is the narrowest board that allows 20.

Lower bounds use *separable pagoda functions* `g(x) · ω^{|y − r|}`: Conway's weight is the case
`g(x) = ω^{|x − c|}`, and on a strip any nonnegative `g` with `g(x+2) ≤ g(x) + g(x+1)` and
`g(x) ≤ g(x+2) + g(x+1)` works (`PagodaW`). For each target column one such function (found by
linear programming) gives every set of `k` cells total value `< 1` (`cells_bound_top`, a threshold
argument over the top cells of each column). Conway's weight suffices except for the inner columns
of widths 6, 7 and 8: on widths 7 and 8 the 19 best cells weigh *exactly* 1 under Conway's weight,
and the column weights `(0, ½, ½, 1, ½, ½, 0)` and `(0, ω, ω², 1, ω, ω², ω³, ω⁴)` finish the job.
Upper bounds are explicit plays, checked move by move.
-/

open Finset

set_option linter.unusedSectionVars false
set_option linter.unusedSimpArgs false
set_option linter.deprecated false
set_option linter.unusedVariables false
set_option linter.unusedTactic false
set_option linter.unreachableTactic false
set_option linter.unnecessarySeqFocus false
set_option maxHeartbeats 4000000

namespace ConwaySoldiers

/-! ## Precise bounds on `ω` (Fibonacci ratios `F₃₀/F₃₁ < ω < F₃₁/F₃₂`) -/

lemma ω_lo : (832040 : ℝ) / 1346269 < ω := by
  have h := sqrt5_sq; have h0 := Real.sqrt_nonneg 5
  unfold ω; nlinarith

lemma ω_hi : ω < (1346269 : ℝ) / 2178309 := by
  have h := sqrt5_sq; have h0 := Real.sqrt_nonneg 5
  unfold ω; nlinarith

/-! Powers of `ω` as linear forms `a + bω`. -/

lemma ωp2 : ω ^ 2 = -ω + 1 := by
  linear_combination (1) * ω_sq_add

lemma ωp3 : ω ^ 3 = 2*ω - 1 := by
  linear_combination (ω - 1) * ω_sq_add

lemma ωp4 : ω ^ 4 = -3*ω + 2 := by
  linear_combination (ω ^ 2 - ω + 2) * ω_sq_add

lemma ωp5 : ω ^ 5 = 5*ω - 3 := by
  linear_combination (ω ^ 3 - ω ^ 2 + 2*ω - 3) * ω_sq_add

lemma ωp6 : ω ^ 6 = -8*ω + 5 := by
  linear_combination (ω ^ 4 - ω ^ 3 + 2*ω ^ 2 - 3*ω + 5) * ω_sq_add

lemma ωp7 : ω ^ 7 = 13*ω - 8 := by
  linear_combination (ω ^ 5 - ω ^ 4 + 2*ω ^ 3 - 3*ω ^ 2 + 5*ω - 8) * ω_sq_add

lemma ωp8 : ω ^ 8 = -21*ω + 13 := by
  linear_combination (ω ^ 6 - ω ^ 5 + 2*ω ^ 4 - 3*ω ^ 3 + 5*ω ^ 2 - 8*ω + 13) * ω_sq_add

lemma ωp9 : ω ^ 9 = 34*ω - 21 := by
  linear_combination (ω ^ 7 - ω ^ 6 + 2*ω ^ 5 - 3*ω ^ 4 + 5*ω ^ 3 - 8*ω ^ 2 + 13*ω - 21) * ω_sq_add

lemma ωp10 : ω ^ 10 = -55*ω + 34 := by
  linear_combination (ω ^ 8 - ω ^ 7 + 2*ω ^ 6 - 3*ω ^ 5 + 5*ω ^ 4 - 8*ω ^ 3 + 13*ω ^ 2 - 21*ω + 34) * ω_sq_add

lemma ωp11 : ω ^ 11 = 89*ω - 55 := by
  linear_combination (ω ^ 9 - ω ^ 8 + 2*ω ^ 7 - 3*ω ^ 6 + 5*ω ^ 5 - 8*ω ^ 4 + 13*ω ^ 3 - 21*ω ^ 2 + 34*ω - 55) * ω_sq_add

lemma ωp12 : ω ^ 12 = -144*ω + 89 := by
  linear_combination (ω ^ 10 - ω ^ 9 + 2*ω ^ 8 - 3*ω ^ 7 + 5*ω ^ 6 - 8*ω ^ 5 + 13*ω ^ 4 - 21*ω ^ 3 + 34*ω ^ 2 - 55*ω + 89) * ω_sq_add

lemma ωp13 : ω ^ 13 = 233*ω - 144 := by
  linear_combination (ω ^ 11 - ω ^ 10 + 2*ω ^ 9 - 3*ω ^ 8 + 5*ω ^ 7 - 8*ω ^ 6 + 13*ω ^ 5 - 21*ω ^ 4 + 34*ω ^ 3 - 55*ω ^ 2 + 89*ω - 144) * ω_sq_add

lemma ωp14 : ω ^ 14 = -377*ω + 233 := by
  linear_combination (ω ^ 12 - ω ^ 11 + 2*ω ^ 10 - 3*ω ^ 9 + 5*ω ^ 8 - 8*ω ^ 7 + 13*ω ^ 6 - 21*ω ^ 5 + 34*ω ^ 4 - 55*ω ^ 3 + 89*ω ^ 2 - 144*ω + 233) * ω_sq_add

lemma ωp15 : ω ^ 15 = 610*ω - 377 := by
  linear_combination (ω ^ 13 - ω ^ 12 + 2*ω ^ 11 - 3*ω ^ 10 + 5*ω ^ 9 - 8*ω ^ 8 + 13*ω ^ 7 - 21*ω ^ 6 + 34*ω ^ 5 - 55*ω ^ 4 + 89*ω ^ 3 - 144*ω ^ 2 + 233*ω - 377) * ω_sq_add

lemma ωp16 : ω ^ 16 = -987*ω + 610 := by
  linear_combination (ω ^ 14 - ω ^ 13 + 2*ω ^ 12 - 3*ω ^ 11 + 5*ω ^ 10 - 8*ω ^ 9 + 13*ω ^ 8 - 21*ω ^ 7 + 34*ω ^ 6 - 55*ω ^ 5 + 89*ω ^ 4 - 144*ω ^ 3 + 233*ω ^ 2 - 377*ω + 610) * ω_sq_add

lemma ωp17 : ω ^ 17 = 1597*ω - 987 := by
  linear_combination (ω ^ 15 - ω ^ 14 + 2*ω ^ 13 - 3*ω ^ 12 + 5*ω ^ 11 - 8*ω ^ 10 + 13*ω ^ 9 - 21*ω ^ 8 + 34*ω ^ 7 - 55*ω ^ 6 + 89*ω ^ 5 - 144*ω ^ 4 + 233*ω ^ 3 - 377*ω ^ 2 + 610*ω - 987) * ω_sq_add

lemma ωp18 : ω ^ 18 = -2584*ω + 1597 := by
  linear_combination (ω ^ 16 - ω ^ 15 + 2*ω ^ 14 - 3*ω ^ 13 + 5*ω ^ 12 - 8*ω ^ 11 + 13*ω ^ 10 - 21*ω ^ 9 + 34*ω ^ 8 - 55*ω ^ 7 + 89*ω ^ 6 - 144*ω ^ 5 + 233*ω ^ 4 - 377*ω ^ 3 + 610*ω ^ 2 - 987*ω + 1597) * ω_sq_add

lemma ωp19 : ω ^ 19 = 4181*ω - 2584 := by
  linear_combination (ω ^ 17 - ω ^ 16 + 2*ω ^ 15 - 3*ω ^ 14 + 5*ω ^ 13 - 8*ω ^ 12 + 13*ω ^ 11 - 21*ω ^ 10 + 34*ω ^ 9 - 55*ω ^ 8 + 89*ω ^ 7 - 144*ω ^ 6 + 233*ω ^ 5 - 377*ω ^ 4 + 610*ω ^ 3 - 987*ω ^ 2 + 1597*ω - 2584) * ω_sq_add

lemma ωp20 : ω ^ 20 = -6765*ω + 4181 := by
  linear_combination (ω ^ 18 - ω ^ 17 + 2*ω ^ 16 - 3*ω ^ 15 + 5*ω ^ 14 - 8*ω ^ 13 + 13*ω ^ 12 - 21*ω ^ 11 + 34*ω ^ 10 - 55*ω ^ 9 + 89*ω ^ 8 - 144*ω ^ 7 + 233*ω ^ 6 - 377*ω ^ 5 + 610*ω ^ 4 - 987*ω ^ 3 + 1597*ω ^ 2 - 2584*ω + 4181) * ω_sq_add


/-! ## Separable pagoda functions on a strip -/

/-- Conditions making `g(x) · ω^{|y − r|}` a pagoda function on the width-`w` board. -/
structure PagodaW (w : ℕ) (g : ℤ → ℝ) : Prop where
  nonneg : ∀ x, 0 ≤ g x
  right : ∀ x : ℤ, 0 ≤ x → x + 2 < w → g (x + 2) ≤ g x + g (x + 1)
  left : ∀ x : ℤ, 0 ≤ x → x + 2 < w → g x ≤ g (x + 2) + g (x + 1)

lemma gw_nonnegW {w : ℕ} {g : ℤ → ℝ} (hg : PagodaW w g) (c p : Pos) : 0 ≤ gw g c p :=
  mul_nonneg (hg.nonneg _) (pow_nonneg ω_pos.le _)

lemma gw_jumpW {w : ℕ} {g : ℤ → ℝ} (hg : PagodaW w g) (c a v : Pos) (hv : v ∈ dirs)
    (ha : InStrip w a) (hb : InStrip w (a + v + v)) :
    gw g c (a + v + v) ≤ gw g c a + gw g c (a + v) := by
  simp only [dirs, Finset.mem_insert, Finset.mem_singleton] at hv
  have hX : 0 ≤ ω ^ (a.2 - c.2).natAbs := pow_nonneg ω_pos.le _
  rcases hv with rfl | rfl | rfl | rfl
  · simp only [InStrip, Prod.fst_add] at ha hb
    unfold gw
    simp only [Prod.fst_add, Prod.snd_add, add_zero]
    have h := hg.right a.1 ha.1 (by omega)
    rw [show a.1 + 1 + 1 = a.1 + 2 by ring]
    have := mul_le_mul_of_nonneg_right h hX
    linarith
  · simp only [InStrip, Prod.fst_add] at ha hb
    unfold gw
    simp only [Prod.fst_add, Prod.snd_add, add_zero]
    have h := hg.left (a.1 + -1 + -1) (by omega) (by omega)
    rw [show a.1 + -1 + -1 + 2 = a.1 by ring, show a.1 + -1 + -1 + 1 = a.1 + -1 by ring] at h
    have := mul_le_mul_of_nonneg_right h hX
    linarith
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

lemma GW_reachW {w : ℕ} {g : ℤ → ℝ} (hg : PagodaW w g) (c : Pos) {S₀ S : Finset Pos}
    (h0 : ∀ p ∈ S₀, InStrip w p) (h : Relation.ReflTransGen (StripJump w) S₀ S) :
    GW g c S ≤ GW g c S₀ := by
  induction h with
  | refl => exact le_rfl
  | tail hrest hj ih =>
    obtain ⟨hjump, hT⟩ := hj
    refine le_trans ?_ ih
    have hstrip := strip_invariant h0 hrest
    rcases hjump with ⟨a, v, hv, ha, hc', hb⟩
    exact sum_jump_le (gw g c) hv ha hc' hb
      (gw_jumpW hg c a v hv (hstrip a ha) (hT _ (Finset.mem_insert_self _ _)))

/-- Conway's column weights `ω^{|x − c|}`. -/
noncomputable def gc (c : ℤ) (x : ℤ) : ℝ := ω ^ (x - c).natAbs

lemma gc_pagoda (w : ℕ) (c : ℤ) : PagodaW w (gc c) where
  nonneg x := pow_nonneg ω_pos.le _
  right x _ _ := by
    unfold gc
    exact pow_step _ _ _ (by omega) (by omega)
  left x _ _ := by
    unfold gc
    exact pow_step _ _ _ (by omega) (by omega)

/-! ## A threshold bound over the top cells of each column -/

/-- The top `m x` cells (rows `0, −1, …, −(m x − 1)`) of each column `x < w`. -/
def topCells (w : ℕ) (m : ℕ → ℕ) : Finset Pos :=
  (range w).biUnion fun x => (range (m x)).image fun j : ℕ => ((x : ℤ), -(j : ℤ))

lemma mem_topCells {w : ℕ} {m : ℕ → ℕ} {p : Pos} :
    p ∈ topCells w m ↔ ∃ x < w, ∃ j < m x, ((x : ℤ), -(j : ℤ)) = p := by
  unfold topCells
  simp only [mem_biUnion, mem_range, mem_image]

lemma sum_topCells (w : ℕ) (m : ℕ → ℕ) (F : Pos → ℝ) :
    ∑ p ∈ topCells w m, F p = ∑ x ∈ range w, ∑ j ∈ range (m x), F ((x : ℤ), -(j : ℤ)) := by
  unfold topCells
  rw [sum_biUnion]
  · refine sum_congr rfl fun x _ => ?_
    rw [sum_image]
    intro j _ j' _ h
    have h2 := congrArg Prod.snd h
    simp only at h2
    omega
  · intro x _ x' _ hxx'
    simp only [Function.onFun]
    rw [disjoint_left]
    intro p hp hp'
    simp only [mem_image] at hp hp'
    obtain ⟨j, _, rfl⟩ := hp
    obtain ⟨j', _, h⟩ := hp'
    have h1 := congrArg Prod.fst h
    simp only at h1
    omega

/-- **Threshold bound.** Let `g` give nonnegative column weights, `m x` the number of top cells
of column `x` whose value is at least `τ`. If the `k` best values fit under 1 (`hbound`), every
set of at most `k` cells of the half-strip has total value `< 1`, against any target at or above
row `r`. -/
theorem cells_bound_top {w r k : ℕ} {g : ℤ → ℝ} (hg0 : ∀ x, 0 ≤ g x) (m : ℕ → ℕ) {τ : ℝ}
    (hτ : 0 ≤ τ) (hin : ∀ x < w, 0 < m x → τ ≤ g x * ω ^ (r + m x - 1))
    (hout : ∀ x < w, g x * ω ^ (r + m x) ≤ τ)
    (hbound : (k : ℝ) * τ + ∑ x ∈ range w, ∑ j ∈ range (m x), (g x * ω ^ (r + j) - τ) < 1)
    (c : Pos) (hc2 : (r : ℤ) ≤ c.2) (S : Finset Pos) (hS : ∀ p ∈ S, InStrip w p ∧ p.2 ≤ 0)
    (hcard : S.card ≤ k) : GW g c S < 1 := by
  have hω := ω_pos
  have hω1 := ω_lt_one
  set c₀ : Pos := ((0 : ℤ), (r : ℤ)) with hc₀
  have hval : ∀ x j : ℕ, gw g c₀ ((x : ℤ), -(j : ℤ)) = g x * ω ^ (r + j) := by
    intro x j
    simp only [gw, hc₀]
    congr 2
    omega
  have hmono : GW g c S ≤ ∑ p ∈ S, gw g c₀ p := by
    refine sum_le_sum fun p hp => ?_
    have hp2 := (hS p hp).2
    unfold gw
    refine mul_le_mul_of_nonneg_left ?_ (hg0 _)
    apply pow_le_pow_of_le_one hω.le hω1.le
    simp only [hc₀]
    omega
  have hout' : ∀ p ∈ S, p ∉ topCells w m → gw g c₀ p ≤ τ := by
    intro p hp hpT
    obtain ⟨⟨h0, hw⟩, hp2⟩ := hS p hp
    obtain ⟨x, hx⟩ : ∃ x : ℕ, (x : ℤ) = p.1 := ⟨p.1.toNat, Int.toNat_of_nonneg h0⟩
    obtain ⟨j, hj⟩ : ∃ j : ℕ, (j : ℤ) = -p.2 := ⟨(-p.2).toNat, Int.toNat_of_nonneg (by omega)⟩
    have hp' : ((x : ℤ), -(j : ℤ)) = p := Prod.ext hx (by show -(j : ℤ) = p.2; omega)
    have hxw : x < w := by omega
    have hjm : m x ≤ j := by
      by_contra hlt
      exact hpT (mem_topCells.2 ⟨x, hxw, j, not_le.mp hlt, hp'⟩)
    rw [← hp', hval]
    calc g x * ω ^ (r + j) ≤ g x * ω ^ (r + m x) :=
          mul_le_mul_of_nonneg_left (pow_le_pow_of_le_one hω.le hω1.le (by omega)) (hg0 _)
      _ ≤ τ := hout x hxw
  have hin' : ∀ p ∈ topCells w m, τ ≤ gw g c₀ p := by
    intro p hpT
    obtain ⟨x, hxw, j, hj, rfl⟩ := mem_topCells.1 hpT
    rw [hval]
    calc τ ≤ g x * ω ^ (r + m x - 1) := hin x hxw (by omega)
      _ ≤ g x * ω ^ (r + j) :=
          mul_le_mul_of_nonneg_left (pow_le_pow_of_le_one hω.le hω1.le (by omega)) (hg0 _)
  have hT : ∑ p ∈ topCells w m, (gw g c₀ p - τ)
      = ∑ x ∈ range w, ∑ j ∈ range (m x), (g x * ω ^ (r + j) - τ) := by
    rw [sum_topCells]
    refine sum_congr rfl fun x _ => sum_congr rfl fun j _ => ?_
    rw [hval]
  have hb := threshold_bound (gw g c₀) τ (topCells w m) S k hcard hτ hout' hin'
  rw [hT] at hb
  unfold GW at hmono ⊢
  linarith

/-! ## The lower bounds, one target column at a time -/


def m5_0 (x : ℕ) : ℕ := if x = 0 then 6 else if x = 1 then 5 else if x = 2 then 4 else if x = 3 then 3 else if x = 4 then 2 else 0

lemma bnd5_0 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 5 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 20) : GW (gc 0) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 5) (r := 4) (k := 20) (gc_pagoda 5 0).nonneg m5_0
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m5_0] at hm; done) | (norm_num [m5_0, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m5_0, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m5_0, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m5_1 (x : ℕ) : ℕ := if x = 0 then 5 else if x = 1 then 6 else if x = 2 then 5 else if x = 3 then 4 else if x = 4 then 3 else 0

lemma bnd5_1 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 5 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 20) : GW (gc 1) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 5) (r := 4) (k := 20) (gc_pagoda 5 1).nonneg m5_1
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m5_1] at hm; done) | (norm_num [m5_1, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m5_1, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m5_1, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m5_2 (x : ℕ) : ℕ := if x = 0 then 4 else if x = 1 then 5 else if x = 2 then 6 else if x = 3 then 5 else if x = 4 then 4 else 0

lemma bnd5_2 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 5 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 20) : GW (gc 2) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 5) (r := 4) (k := 20) (gc_pagoda 5 2).nonneg m5_2
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m5_2] at hm; done) | (norm_num [m5_2, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m5_2, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m5_2, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m5_3 (x : ℕ) : ℕ := if x = 0 then 3 else if x = 1 then 4 else if x = 2 then 5 else if x = 3 then 6 else if x = 4 then 5 else 0

lemma bnd5_3 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 5 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 20) : GW (gc 3) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 5) (r := 4) (k := 20) (gc_pagoda 5 3).nonneg m5_3
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m5_3] at hm; done) | (norm_num [m5_3, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m5_3, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m5_3, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m5_4 (x : ℕ) : ℕ := if x = 0 then 2 else if x = 1 then 3 else if x = 2 then 4 else if x = 3 then 5 else if x = 4 then 6 else 0

lemma bnd5_4 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 5 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 20) : GW (gc 4) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 5) (r := 4) (k := 20) (gc_pagoda 5 4).nonneg m5_4
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m5_4] at hm; done) | (norm_num [m5_4, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m5_4, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m5_4, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

/-- **No army of at most 20 soldiers reaches row 4 on the 5-wide board.** -/
theorem fail_w5 (S₀ : Finset Pos) (hS₀ : ∀ p ∈ S₀, InStrip 5 p ∧ p.2 ≤ 0)
    (hcard : S₀.card ≤ 20) (S : Finset Pos) (hS : Relation.ReflTransGen (StripJump 5) S₀ S) :
    ∀ p ∈ S, p.2 < 4 := by
  intro c hc
  by_contra hrow'
  have hrow : 4 ≤ c.2 := not_lt.mp hrow'
  have h0 : ∀ p ∈ S₀, InStrip 5 p := fun p hp => (hS₀ p hp).1
  obtain ⟨hc0, hcw⟩ := strip_invariant h0 hS c hc
  push_cast at hcw
  have key : ∀ g : ℤ → ℝ, PagodaW 5 g → g c.1 = 1 → GW g c S₀ < 1 → False := by
    intro g hg hgc hlt
    have h1 := (GW_reachW hg c h0 hS).trans_lt hlt
    have h2 : gw g c c ≤ GW g c S := single_le_sum (fun p _ => gw_nonnegW hg c p) hc
    have h3 : gw g c c = 1 := by simp [gw, hgc]
    linarith
  rcases (show c.1 = 0 ∨ c.1 = 1 ∨ c.1 = 2 ∨ c.1 = 3 ∨ c.1 = 4 by omega) with h | h | h | h | h
  · exact key (gc 0) (gc_pagoda 5 0) (by rw [h]; norm_num [gc]) (bnd5_0 c hrow S₀ hS₀ hcard)
  · exact key (gc 1) (gc_pagoda 5 1) (by rw [h]; norm_num [gc]) (bnd5_1 c hrow S₀ hS₀ hcard)
  · exact key (gc 2) (gc_pagoda 5 2) (by rw [h]; norm_num [gc]) (bnd5_2 c hrow S₀ hS₀ hcard)
  · exact key (gc 3) (gc_pagoda 5 3) (by rw [h]; norm_num [gc]) (bnd5_3 c hrow S₀ hS₀ hcard)
  · exact key (gc 4) (gc_pagoda 5 4) (by rw [h]; norm_num [gc]) (bnd5_4 c hrow S₀ hS₀ hcard)

def m6_0 (x : ℕ) : ℕ := if x = 0 then 6 else if x = 1 then 5 else if x = 2 then 4 else if x = 3 then 3 else if x = 4 then 2 else if x = 5 then 1 else 0

lemma bnd6_0 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 6 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 20) : GW (gc 0) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 6) (r := 4) (k := 20) (gc_pagoda 6 0).nonneg m6_0
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m6_0] at hm; done) | (norm_num [m6_0, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m6_0, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m6_0, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m6_1 (x : ℕ) : ℕ := if x = 0 then 5 else if x = 1 then 6 else if x = 2 then 5 else if x = 3 then 4 else if x = 4 then 3 else if x = 5 then 2 else 0

lemma bnd6_1 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 6 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 20) : GW (gc 1) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 6) (r := 4) (k := 20) (gc_pagoda 6 1).nonneg m6_1
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m6_1] at hm; done) | (norm_num [m6_1, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m6_1, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m6_1, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m6_2 (x : ℕ) : ℕ := if x = 0 then 4 else if x = 1 then 4 else if x = 2 then 5 else if x = 3 then 4 else if x = 4 then 4 else if x = 5 then 0 else 0

noncomputable def g6_2 (x : ℤ) : ℝ :=
  if x = 0 then 1/2 else if x = 1 then 1/2 else if x = 2 then 1 else if x = 3 then 1/2 else if x = 4 then 1/2 else if x = 5 then 0 else 0

lemma g6_2_pag : PagodaW 6 g6_2 where
  nonneg x := by
    have := ω_pos
    unfold g6_2; split_ifs <;> positivity
  right x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < 4 := by push_cast at hx; omega
    interval_cases x <;> norm_num [g6_2] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  left x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < 4 := by push_cast at hx; omega
    interval_cases x <;> norm_num [g6_2] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

lemma bnd6_2 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 6 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 20) : GW g6_2 cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 6) (r := 4) (k := 20) g6_2_pag.nonneg m6_2
    (τ := ω ^ 7/2) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m6_2] at hm; done) | (norm_num [m6_2, g6_2] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m6_2, g6_2] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m6_2, g6_2]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m6_3 (x : ℕ) : ℕ := if x = 0 then 0 else if x = 1 then 4 else if x = 2 then 4 else if x = 3 then 5 else if x = 4 then 4 else if x = 5 then 4 else 0

noncomputable def g6_3 (x : ℤ) : ℝ :=
  if x = 0 then 0 else if x = 1 then 1/2 else if x = 2 then 1/2 else if x = 3 then 1 else if x = 4 then 1/2 else if x = 5 then 1/2 else 0

lemma g6_3_pag : PagodaW 6 g6_3 where
  nonneg x := by
    have := ω_pos
    unfold g6_3; split_ifs <;> positivity
  right x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < 4 := by push_cast at hx; omega
    interval_cases x <;> norm_num [g6_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  left x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < 4 := by push_cast at hx; omega
    interval_cases x <;> norm_num [g6_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

lemma bnd6_3 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 6 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 20) : GW g6_3 cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 6) (r := 4) (k := 20) g6_3_pag.nonneg m6_3
    (τ := ω ^ 7/2) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m6_3] at hm; done) | (norm_num [m6_3, g6_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m6_3, g6_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m6_3, g6_3]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m6_4 (x : ℕ) : ℕ := if x = 0 then 2 else if x = 1 then 3 else if x = 2 then 4 else if x = 3 then 5 else if x = 4 then 6 else if x = 5 then 5 else 0

lemma bnd6_4 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 6 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 20) : GW (gc 4) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 6) (r := 4) (k := 20) (gc_pagoda 6 4).nonneg m6_4
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m6_4] at hm; done) | (norm_num [m6_4, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m6_4, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m6_4, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m6_5 (x : ℕ) : ℕ := if x = 0 then 1 else if x = 1 then 2 else if x = 2 then 3 else if x = 3 then 4 else if x = 4 then 5 else if x = 5 then 6 else 0

lemma bnd6_5 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 6 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 20) : GW (gc 5) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 6) (r := 4) (k := 20) (gc_pagoda 6 5).nonneg m6_5
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m6_5] at hm; done) | (norm_num [m6_5, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m6_5, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m6_5, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

/-- **No army of at most 20 soldiers reaches row 4 on the 6-wide board.** -/
theorem fail_w6 (S₀ : Finset Pos) (hS₀ : ∀ p ∈ S₀, InStrip 6 p ∧ p.2 ≤ 0)
    (hcard : S₀.card ≤ 20) (S : Finset Pos) (hS : Relation.ReflTransGen (StripJump 6) S₀ S) :
    ∀ p ∈ S, p.2 < 4 := by
  intro c hc
  by_contra hrow'
  have hrow : 4 ≤ c.2 := not_lt.mp hrow'
  have h0 : ∀ p ∈ S₀, InStrip 6 p := fun p hp => (hS₀ p hp).1
  obtain ⟨hc0, hcw⟩ := strip_invariant h0 hS c hc
  push_cast at hcw
  have key : ∀ g : ℤ → ℝ, PagodaW 6 g → g c.1 = 1 → GW g c S₀ < 1 → False := by
    intro g hg hgc hlt
    have h1 := (GW_reachW hg c h0 hS).trans_lt hlt
    have h2 : gw g c c ≤ GW g c S := single_le_sum (fun p _ => gw_nonnegW hg c p) hc
    have h3 : gw g c c = 1 := by simp [gw, hgc]
    linarith
  rcases (show c.1 = 0 ∨ c.1 = 1 ∨ c.1 = 2 ∨ c.1 = 3 ∨ c.1 = 4 ∨ c.1 = 5 by omega) with h | h | h | h | h | h
  · exact key (gc 0) (gc_pagoda 6 0) (by rw [h]; norm_num [gc]) (bnd6_0 c hrow S₀ hS₀ hcard)
  · exact key (gc 1) (gc_pagoda 6 1) (by rw [h]; norm_num [gc]) (bnd6_1 c hrow S₀ hS₀ hcard)
  · exact key g6_2 g6_2_pag (by rw [h]; norm_num [g6_2]) (bnd6_2 c hrow S₀ hS₀ hcard)
  · exact key g6_3 g6_3_pag (by rw [h]; norm_num [g6_3]) (bnd6_3 c hrow S₀ hS₀ hcard)
  · exact key (gc 4) (gc_pagoda 6 4) (by rw [h]; norm_num [gc]) (bnd6_4 c hrow S₀ hS₀ hcard)
  · exact key (gc 5) (gc_pagoda 6 5) (by rw [h]; norm_num [gc]) (bnd6_5 c hrow S₀ hS₀ hcard)

def m7_0 (x : ℕ) : ℕ := if x = 0 then 6 else if x = 1 then 5 else if x = 2 then 4 else if x = 3 then 3 else if x = 4 then 2 else if x = 5 then 1 else if x = 6 then 0 else 0

lemma bnd7_0 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 7 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 0) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 7) (r := 4) (k := 19) (gc_pagoda 7 0).nonneg m7_0
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m7_0] at hm; done) | (norm_num [m7_0, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m7_0, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m7_0, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m7_1 (x : ℕ) : ℕ := if x = 0 then 4 else if x = 1 then 5 else if x = 2 then 4 else if x = 3 then 3 else if x = 4 then 2 else if x = 5 then 1 else if x = 6 then 0 else 0

lemma bnd7_1 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 7 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 1) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 7) (r := 4) (k := 19) (gc_pagoda 7 1).nonneg m7_1
    (τ := ω ^ 8) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m7_1] at hm; done) | (norm_num [m7_1, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m7_1, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m7_1, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m7_2 (x : ℕ) : ℕ := if x = 0 then 3 else if x = 1 then 4 else if x = 2 then 5 else if x = 3 then 4 else if x = 4 then 3 else if x = 5 then 2 else if x = 6 then 1 else 0

lemma bnd7_2 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 7 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 2) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 7) (r := 4) (k := 19) (gc_pagoda 7 2).nonneg m7_2
    (τ := ω ^ 8) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m7_2] at hm; done) | (norm_num [m7_2, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m7_2, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m7_2, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m7_3 (x : ℕ) : ℕ := if x = 0 then 0 else if x = 1 then 4 else if x = 2 then 4 else if x = 3 then 5 else if x = 4 then 4 else if x = 5 then 4 else if x = 6 then 0 else 0

noncomputable def g7_3 (x : ℤ) : ℝ :=
  if x = 0 then 0 else if x = 1 then 1/2 else if x = 2 then 1/2 else if x = 3 then 1 else if x = 4 then 1/2 else if x = 5 then 1/2 else if x = 6 then 0 else 0

lemma g7_3_pag : PagodaW 7 g7_3 where
  nonneg x := by
    have := ω_pos
    unfold g7_3; split_ifs <;> positivity
  right x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < 5 := by push_cast at hx; omega
    interval_cases x <;> norm_num [g7_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  left x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < 5 := by push_cast at hx; omega
    interval_cases x <;> norm_num [g7_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

lemma bnd7_3 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 7 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW g7_3 cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 7) (r := 4) (k := 19) g7_3_pag.nonneg m7_3
    (τ := ω ^ 7/2) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m7_3] at hm; done) | (norm_num [m7_3, g7_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m7_3, g7_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m7_3, g7_3]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m7_4 (x : ℕ) : ℕ := if x = 0 then 1 else if x = 1 then 2 else if x = 2 then 3 else if x = 3 then 4 else if x = 4 then 5 else if x = 5 then 4 else if x = 6 then 3 else 0

lemma bnd7_4 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 7 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 4) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 7) (r := 4) (k := 19) (gc_pagoda 7 4).nonneg m7_4
    (τ := ω ^ 8) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m7_4] at hm; done) | (norm_num [m7_4, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m7_4, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m7_4, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m7_5 (x : ℕ) : ℕ := if x = 0 then 0 else if x = 1 then 1 else if x = 2 then 2 else if x = 3 then 3 else if x = 4 then 4 else if x = 5 then 5 else if x = 6 then 4 else 0

lemma bnd7_5 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 7 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 5) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 7) (r := 4) (k := 19) (gc_pagoda 7 5).nonneg m7_5
    (τ := ω ^ 8) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m7_5] at hm; done) | (norm_num [m7_5, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m7_5, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m7_5, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m7_6 (x : ℕ) : ℕ := if x = 0 then 0 else if x = 1 then 1 else if x = 2 then 2 else if x = 3 then 3 else if x = 4 then 4 else if x = 5 then 5 else if x = 6 then 6 else 0

lemma bnd7_6 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 7 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 6) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 7) (r := 4) (k := 19) (gc_pagoda 7 6).nonneg m7_6
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m7_6] at hm; done) | (norm_num [m7_6, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m7_6, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m7_6, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

/-- **No army of at most 19 soldiers reaches row 4 on the 7-wide board.** -/
theorem fail_w7 (S₀ : Finset Pos) (hS₀ : ∀ p ∈ S₀, InStrip 7 p ∧ p.2 ≤ 0)
    (hcard : S₀.card ≤ 19) (S : Finset Pos) (hS : Relation.ReflTransGen (StripJump 7) S₀ S) :
    ∀ p ∈ S, p.2 < 4 := by
  intro c hc
  by_contra hrow'
  have hrow : 4 ≤ c.2 := not_lt.mp hrow'
  have h0 : ∀ p ∈ S₀, InStrip 7 p := fun p hp => (hS₀ p hp).1
  obtain ⟨hc0, hcw⟩ := strip_invariant h0 hS c hc
  push_cast at hcw
  have key : ∀ g : ℤ → ℝ, PagodaW 7 g → g c.1 = 1 → GW g c S₀ < 1 → False := by
    intro g hg hgc hlt
    have h1 := (GW_reachW hg c h0 hS).trans_lt hlt
    have h2 : gw g c c ≤ GW g c S := single_le_sum (fun p _ => gw_nonnegW hg c p) hc
    have h3 : gw g c c = 1 := by simp [gw, hgc]
    linarith
  rcases (show c.1 = 0 ∨ c.1 = 1 ∨ c.1 = 2 ∨ c.1 = 3 ∨ c.1 = 4 ∨ c.1 = 5 ∨ c.1 = 6 by omega) with h | h | h | h | h | h | h
  · exact key (gc 0) (gc_pagoda 7 0) (by rw [h]; norm_num [gc]) (bnd7_0 c hrow S₀ hS₀ hcard)
  · exact key (gc 1) (gc_pagoda 7 1) (by rw [h]; norm_num [gc]) (bnd7_1 c hrow S₀ hS₀ hcard)
  · exact key (gc 2) (gc_pagoda 7 2) (by rw [h]; norm_num [gc]) (bnd7_2 c hrow S₀ hS₀ hcard)
  · exact key g7_3 g7_3_pag (by rw [h]; norm_num [g7_3]) (bnd7_3 c hrow S₀ hS₀ hcard)
  · exact key (gc 4) (gc_pagoda 7 4) (by rw [h]; norm_num [gc]) (bnd7_4 c hrow S₀ hS₀ hcard)
  · exact key (gc 5) (gc_pagoda 7 5) (by rw [h]; norm_num [gc]) (bnd7_5 c hrow S₀ hS₀ hcard)
  · exact key (gc 6) (gc_pagoda 7 6) (by rw [h]; norm_num [gc]) (bnd7_6 c hrow S₀ hS₀ hcard)

def m8_0 (x : ℕ) : ℕ := if x = 0 then 6 else if x = 1 then 5 else if x = 2 then 4 else if x = 3 then 3 else if x = 4 then 2 else if x = 5 then 1 else if x = 6 then 0 else if x = 7 then 0 else 0

lemma bnd8_0 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 8 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 0) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 8) (r := 4) (k := 19) (gc_pagoda 8 0).nonneg m8_0
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m8_0] at hm; done) | (norm_num [m8_0, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m8_0, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m8_0, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m8_1 (x : ℕ) : ℕ := if x = 0 then 4 else if x = 1 then 5 else if x = 2 then 4 else if x = 3 then 3 else if x = 4 then 2 else if x = 5 then 1 else if x = 6 then 0 else if x = 7 then 0 else 0

lemma bnd8_1 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 8 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 1) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 8) (r := 4) (k := 19) (gc_pagoda 8 1).nonneg m8_1
    (τ := ω ^ 8) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m8_1] at hm; done) | (norm_num [m8_1, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m8_1, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m8_1, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m8_2 (x : ℕ) : ℕ := if x = 0 then 3 else if x = 1 then 4 else if x = 2 then 5 else if x = 3 then 4 else if x = 4 then 3 else if x = 5 then 2 else if x = 6 then 1 else if x = 7 then 0 else 0

lemma bnd8_2 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 8 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 2) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 8) (r := 4) (k := 19) (gc_pagoda 8 2).nonneg m8_2
    (τ := ω ^ 8) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m8_2] at hm; done) | (norm_num [m8_2, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m8_2, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m8_2, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m8_3 (x : ℕ) : ℕ := if x = 0 then 0 else if x = 1 then 4 else if x = 2 then 3 else if x = 3 then 5 else if x = 4 then 4 else if x = 5 then 3 else if x = 6 then 2 else if x = 7 then 1 else 0

noncomputable def g8_3 (x : ℤ) : ℝ :=
  if x = 0 then 0 else if x = 1 then ω else if x = 2 then ω ^ 2 else if x = 3 then 1 else if x = 4 then ω else if x = 5 then ω ^ 2 else if x = 6 then ω ^ 3 else if x = 7 then ω ^ 4 else 0

lemma g8_3_pag : PagodaW 8 g8_3 where
  nonneg x := by
    have := ω_pos
    unfold g8_3; split_ifs <;> positivity
  right x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < 6 := by push_cast at hx; omega
    interval_cases x <;> norm_num [g8_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  left x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < 6 := by push_cast at hx; omega
    interval_cases x <;> norm_num [g8_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

lemma bnd8_3 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 8 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW g8_3 cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 8) (r := 4) (k := 19) g8_3_pag.nonneg m8_3
    (τ := ω ^ 8) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m8_3] at hm; done) | (norm_num [m8_3, g8_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m8_3, g8_3] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m8_3, g8_3]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m8_4 (x : ℕ) : ℕ := if x = 0 then 1 else if x = 1 then 2 else if x = 2 then 3 else if x = 3 then 4 else if x = 4 then 5 else if x = 5 then 3 else if x = 6 then 4 else if x = 7 then 0 else 0

noncomputable def g8_4 (x : ℤ) : ℝ :=
  if x = 0 then ω ^ 4 else if x = 1 then ω ^ 3 else if x = 2 then ω ^ 2 else if x = 3 then ω else if x = 4 then 1 else if x = 5 then ω ^ 2 else if x = 6 then ω else if x = 7 then 0 else 0

lemma g8_4_pag : PagodaW 8 g8_4 where
  nonneg x := by
    have := ω_pos
    unfold g8_4; split_ifs <;> positivity
  right x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < 6 := by push_cast at hx; omega
    interval_cases x <;> norm_num [g8_4] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  left x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < 6 := by push_cast at hx; omega
    interval_cases x <;> norm_num [g8_4] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

lemma bnd8_4 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 8 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW g8_4 cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 8) (r := 4) (k := 19) g8_4_pag.nonneg m8_4
    (τ := ω ^ 8) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m8_4] at hm; done) | (norm_num [m8_4, g8_4] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m8_4, g8_4] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m8_4, g8_4]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m8_5 (x : ℕ) : ℕ := if x = 0 then 0 else if x = 1 then 1 else if x = 2 then 2 else if x = 3 then 3 else if x = 4 then 4 else if x = 5 then 5 else if x = 6 then 4 else if x = 7 then 3 else 0

lemma bnd8_5 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 8 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 5) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 8) (r := 4) (k := 19) (gc_pagoda 8 5).nonneg m8_5
    (τ := ω ^ 8) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m8_5] at hm; done) | (norm_num [m8_5, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m8_5, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m8_5, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m8_6 (x : ℕ) : ℕ := if x = 0 then 0 else if x = 1 then 0 else if x = 2 then 1 else if x = 3 then 2 else if x = 4 then 3 else if x = 5 then 4 else if x = 6 then 5 else if x = 7 then 4 else 0

lemma bnd8_6 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 8 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 6) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 8) (r := 4) (k := 19) (gc_pagoda 8 6).nonneg m8_6
    (τ := ω ^ 8) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m8_6] at hm; done) | (norm_num [m8_6, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m8_6, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m8_6, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

def m8_7 (x : ℕ) : ℕ := if x = 0 then 0 else if x = 1 then 0 else if x = 2 then 1 else if x = 3 then 2 else if x = 4 then 3 else if x = 5 then 4 else if x = 6 then 5 else if x = 7 then 6 else 0

lemma bnd8_7 (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip 8 p ∧ p.2 ≤ 0) (hcard : S.card ≤ 19) : GW (gc 7) cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := 8) (r := 4) (k := 19) (gc_pagoda 8 7).nonneg m8_7
    (τ := ω ^ 9) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [m8_7] at hm; done) | (norm_num [m8_7, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω])
  · intro x hx
    interval_cases x <;> norm_num [m8_7, gc] <;> first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]
  · norm_num [Finset.sum_range_succ, m8_7, gc]
    first | done | (ring_nf <;> linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]) | linarith [ωp2, ωp3, ωp4, ωp5, ωp6, ωp7, ωp8, ωp9, ωp10, ωp11, ωp12, ωp13, ωp14, ωp15, ωp16, ωp17, ωp18, ωp19, ωp20, hl, hh, hω]

/-- **No army of at most 19 soldiers reaches row 4 on the 8-wide board.** -/
theorem fail_w8 (S₀ : Finset Pos) (hS₀ : ∀ p ∈ S₀, InStrip 8 p ∧ p.2 ≤ 0)
    (hcard : S₀.card ≤ 19) (S : Finset Pos) (hS : Relation.ReflTransGen (StripJump 8) S₀ S) :
    ∀ p ∈ S, p.2 < 4 := by
  intro c hc
  by_contra hrow'
  have hrow : 4 ≤ c.2 := not_lt.mp hrow'
  have h0 : ∀ p ∈ S₀, InStrip 8 p := fun p hp => (hS₀ p hp).1
  obtain ⟨hc0, hcw⟩ := strip_invariant h0 hS c hc
  push_cast at hcw
  have key : ∀ g : ℤ → ℝ, PagodaW 8 g → g c.1 = 1 → GW g c S₀ < 1 → False := by
    intro g hg hgc hlt
    have h1 := (GW_reachW hg c h0 hS).trans_lt hlt
    have h2 : gw g c c ≤ GW g c S := single_le_sum (fun p _ => gw_nonnegW hg c p) hc
    have h3 : gw g c c = 1 := by simp [gw, hgc]
    linarith
  rcases (show c.1 = 0 ∨ c.1 = 1 ∨ c.1 = 2 ∨ c.1 = 3 ∨ c.1 = 4 ∨ c.1 = 5 ∨ c.1 = 6 ∨ c.1 = 7 by omega) with h | h | h | h | h | h | h | h
  · exact key (gc 0) (gc_pagoda 8 0) (by rw [h]; norm_num [gc]) (bnd8_0 c hrow S₀ hS₀ hcard)
  · exact key (gc 1) (gc_pagoda 8 1) (by rw [h]; norm_num [gc]) (bnd8_1 c hrow S₀ hS₀ hcard)
  · exact key (gc 2) (gc_pagoda 8 2) (by rw [h]; norm_num [gc]) (bnd8_2 c hrow S₀ hS₀ hcard)
  · exact key g8_3 g8_3_pag (by rw [h]; norm_num [g8_3]) (bnd8_3 c hrow S₀ hS₀ hcard)
  · exact key g8_4 g8_4_pag (by rw [h]; norm_num [g8_4]) (bnd8_4 c hrow S₀ hS₀ hcard)
  · exact key (gc 5) (gc_pagoda 8 5) (by rw [h]; norm_num [gc]) (bnd8_5 c hrow S₀ hS₀ hcard)
  · exact key (gc 6) (gc_pagoda 8 6) (by rw [h]; norm_num [gc]) (bnd8_6 c hrow S₀ hS₀ hcard)
  · exact key (gc 7) (gc_pagoda 8 7) (by rw [h]; norm_num [gc]) (bnd8_7 c hrow S₀ hS₀ hcard)


/-! ## Upper bounds: explicit plays -/

/-- A 20-soldier army that reaches `(2, 4)` on the 7-wide board (found by computer search). -/
def army7 : Finset Pos :=
  {(0, 0), (1, 0), (2, 0), (3, 0), (4, 0), (5, 0), (6, 0), (0, -1), (1, -1), (2, -1), (3, -1),
   (4, -1), (5, -1), (0, -2), (1, -2), (2, -2), (3, -2), (4, -2), (2, -3), (4, -3)}
def play7 : List (Pos × Pos) :=
  [((2, -1), (0, 1)), ((2, -3), (0, 1)), ((4, 0), (-1, 0)), ((2, 0), (0, 1)), ((0, 0), (1, 0)),
   ((2, -1), (0, 1)), ((4, -1), (-1, 0)), ((4, -3), (0, 1)), ((5, -1), (-1, 0)),
   ((3, -2), (0, 1)), ((1, -2), (0, 1)), ((6, 0), (-1, 0)), ((0, -2), (0, 1)),
   ((4, 0), (-1, 0)), ((2, 1), (0, 1)), ((2, -1), (0, 1)), ((0, 0), (1, 0)), ((2, 0), (0, 1)),
   ((2, 2), (0, 1))]

/-! ## The table -/

/-- `n` soldiers can reach row `h` on the width-`w` board, and no smaller army can. -/
def MinArmy (w h n : ℕ) : Prop :=
  (∃ S₀ S : Finset Pos, S₀.card = n ∧ (∀ p ∈ S₀, InStrip w p ∧ p.2 ≤ 0) ∧
      Relation.ReflTransGen (StripJump w) S₀ S ∧ ∃ p ∈ S, (h : ℤ) ≤ p.2) ∧
    ∀ S₀ S : Finset Pos, (∀ p ∈ S₀, InStrip w p ∧ p.2 ≤ 0) → S₀.card < n →
      Relation.ReflTransGen (StripJump w) S₀ S → ∀ p ∈ S, p.2 < h

/-- A lone soldier cannot move. -/
lemma stuck {w : ℕ} {S₀ S : Finset Pos} (hcard : S₀.card ≤ 1)
    (h : Relation.ReflTransGen (StripJump w) S₀ S) : S = S₀ := by
  induction h with
  | refl => rfl
  | tail _ hj ih =>
    exfalso
    rw [ih] at hj
    obtain ⟨hjump, _⟩ := hj
    rcases hjump with ⟨a, v, hv, ha, hc, hb⟩
    have hne : a + v ≠ a := by
      simp only [dirs, Finset.mem_insert, Finset.mem_singleton] at hv
      rcases hv with rfl | rfl | rfl | rfl <;> intro h <;> simp [Prod.ext_iff] at h
    have hsub : ({a, a + v} : Finset Pos) ⊆ S₀ := by
      intro p hp
      simp only [Finset.mem_insert, Finset.mem_singleton] at hp
      rcases hp with rfl | rfl <;> assumption
    have := card_le_card hsub
    rw [card_pair hne.symm] at this
    omega

theorem minArmy_1 : MinArmy 1 1 2 := by
  refine ⟨⟨army1, {(0, 1)}, by decide, by decide,
    runOn_sound 1 play1 army1 _ (fun p hp => ((by decide : ∀ p ∈ army1, InStrip 1 p) p hp))
      (by decide), (0, 1), by decide, by norm_num⟩, fun S₀ S h0 hc hS p hp => ?_⟩
  rw [stuck (by omega) hS] at hp
  have := (h0 p hp).2
  push_cast; omega

theorem minArmy_2 : MinArmy 2 1 2 := by
  refine ⟨⟨army1, {(0, 1)}, by decide, by decide,
    runOn_sound 2 play1 army1 _ (fun p hp => ((by decide : ∀ p ∈ army1, InStrip 2 p) p hp))
      (by decide), (0, 1), by decide, by norm_num⟩, fun S₀ S h0 hc hS p hp => ?_⟩
  rw [stuck (by omega) hS] at hp
  have := (h0 p hp).2
  push_cast; omega

theorem minArmy_3 : MinArmy 3 3 10 := by
  obtain ⟨S₀, S, hc, h0, hS, p, hp, h3⟩ := min_army_width3_row3.1
  refine ⟨⟨S₀, S, hc, h0, hS, p, hp, by exact_mod_cast h3⟩, fun S₀ S h0 hc hS p hp => ?_⟩
  have := min_army_width3_row3.2 S₀ S h0 (by omega) hS p hp
  exact_mod_cast this

theorem minArmy_4 : MinArmy 4 3 10 := by
  obtain ⟨S₀, S, hc, h0, hS, p, hp, h3⟩ := min_army_width4_row3.1
  refine ⟨⟨S₀, S, hc, h0, hS, p, hp, by exact_mod_cast h3⟩, fun S₀ S h0 hc hS p hp => ?_⟩
  have := min_army_width4_row3.2 S₀ S h0 (by omega) hS p hp
  exact_mod_cast this

theorem minArmy_5 : MinArmy 5 4 21 := by
  refine ⟨⟨army5, {(2, 4)}, by decide, by decide,
    runOn_sound 5 play5 army5 _ (fun p hp => ((by decide : ∀ p ∈ army5, InStrip 5 p) p hp))
      (by decide), (2, 4), by decide, by norm_num⟩, fun S₀ S h0 hc hS p hp => ?_⟩
  have := fail_w5 S₀ h0 (by omega) S hS p hp
  exact_mod_cast this

theorem minArmy_6 : MinArmy 6 4 21 := by
  refine ⟨⟨army5, {(2, 4)}, by decide, by decide,
    runOn_sound 6 play5 army5 _ (fun p hp => ((by decide : ∀ p ∈ army5, InStrip 6 p) p hp))
      (by decide), (2, 4), by decide, by norm_num⟩, fun S₀ S h0 hc hS p hp => ?_⟩
  have := fail_w6 S₀ h0 (by omega) S hS p hp
  exact_mod_cast this

theorem minArmy_7 : MinArmy 7 4 20 := by
  refine ⟨⟨army7, {(2, 4)}, by decide, by decide,
    runOn_sound 7 play7 army7 _ (fun p hp => ((by decide : ∀ p ∈ army7, InStrip 7 p) p hp))
      (by decide), (2, 4), by decide, by norm_num⟩, fun S₀ S h0 hc hS p hp => ?_⟩
  have := fail_w7 S₀ h0 (by omega) S hS p hp
  exact_mod_cast this

theorem minArmy_8 : MinArmy 8 4 20 := by
  refine ⟨⟨army7, {(2, 4)}, by decide, by decide,
    runOn_sound 8 play7 army7 _ (fun p hp => ((by decide : ∀ p ∈ army7, InStrip 8 p) p hp))
      (by decide), (2, 4), by decide, by norm_num⟩, fun S₀ S h0 hc hS p hp => ?_⟩
  have := fail_w8 S₀ h0 (by omega) S hS p hp
  exact_mod_cast this

/-- **Theorem (smallest armies on narrow boards).** For widths `1, …, 8`, the smallest army that
reaches the highest reachable row `1, 1, 3, 3, 4, 4, 4, 4` has `2, 2, 10, 10, 21, 21, 20, 20`
soldiers. -/
theorem min_army_table :
    MinArmy 1 1 2 ∧ MinArmy 2 1 2 ∧ MinArmy 3 3 10 ∧ MinArmy 4 3 10 ∧
      MinArmy 5 4 21 ∧ MinArmy 6 4 21 ∧ MinArmy 7 4 20 ∧ MinArmy 8 4 20 :=
  ⟨minArmy_1, minArmy_2, minArmy_3, minArmy_4, minArmy_5, minArmy_6, minArmy_7, minArmy_8⟩

end ConwaySoldiers

#print axioms ConwaySoldiers.min_army_table
