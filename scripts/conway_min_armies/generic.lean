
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

