import Mathlib

/-!
# Conway's Soldiers, on the plane and on boards of finite width

* **Part 1** (`conway_soldiers`): Conway's classical theorem (1961). Mathematically and as a
  formalization this is known work, reproduced here as the foundation.
* **Part 2** (`strip_soldiers`): on a board of width `w`, the highest row a finite army can
  reach is `1, 1, 3, 3, 4, 4, …` for `w = 1, 2, 3, 4, 5, 6, …`. Not found in a search of
  the solitaire-army literature (Bell–Hirschberg–Guerrero 2007, Vito 2021, Bruda et al. 2024);
  Winning Ways itself was not checked. The weight arguments are Conway's; the constructions
  were found by computer search. Also `four_columns`: an army starting in columns `0–3` never reaches row 4, even on
  the unbounded board.

## Part 1

Board: `ℤ × ℤ`. Start with any *finite* set of soldiers in the lower half-plane `y ≤ 0`.
Move: a soldier jumps horizontally or vertically over an adjacent soldier into the empty
cell just beyond; the jumped-over soldier is removed.

**Theorem.** No finite sequence of moves ever puts a soldier on row 5 or higher.

(Every finite play of the classical game — whole half-plane filled — only touches finitely
many cells, and is simulated by this model with `S₀` = the touched cells that start occupied.
So this statement covers the classical one.)

**Proof idea.** Fix a target cell `c` with `c.2 ≥ 5`. Weight each cell `p` by `ω ^ d(c,p)`
(Manhattan distance), where `ω = (√5 - 1)/2`, so `ω² + ω = 1`.
* A jump never increases total weight; a jump straight toward `c` preserves it exactly
  (`ω^(k+2) + ω^(k+1) = ω^k`).
* The entire half-plane has weight exactly `1` relative to a target on row 5, so every
  *finite* army weighs strictly less than `1`.
* A soldier on `c` alone weighs `ω⁰ = 1`. Contradiction.
-/

namespace ConwaySoldiers

open Finset

abbrev Pos := ℤ × ℤ

/-! ### The inverse golden ratio -/

noncomputable def ω : ℝ := (Real.sqrt 5 - 1) / 2

lemma sqrt5_sq : Real.sqrt 5 ^ 2 = 5 := Real.sq_sqrt (by norm_num)

lemma ω_sq_add : ω ^ 2 + ω = 1 := by
  have h : ω ^ 2 + ω = (Real.sqrt 5 ^ 2 - 1) / 4 := by unfold ω; ring
  rw [h, sqrt5_sq]; norm_num

lemma ω_pos : 0 < ω := by
  have h0 := Real.sqrt_nonneg 5
  have h := sqrt5_sq
  unfold ω
  nlinarith

lemma ω_lt_one : ω < 1 := by
  have h0 := Real.sqrt_nonneg 5
  have h := sqrt5_sq
  unfold ω
  nlinarith

/-! ### Board, moves, weights -/

/-- Manhattan distance from `c` to `p`. -/
def mdist (c p : Pos) : ℕ := (p.1 - c.1).natAbs + (p.2 - c.2).natAbs

/-- Weight of cell `p` relative to target `c`. -/
noncomputable def w (c p : Pos) : ℝ := ω ^ mdist c p

/-- Total weight of an army relative to target `c`. -/
noncomputable def W (c : Pos) (S : Finset Pos) : ℝ := ∑ p ∈ S, w c p

lemma w_nonneg (c p : Pos) : 0 ≤ w c p := pow_nonneg ω_pos.le _

/-- The four jump directions. -/
def dirs : Finset Pos := {(1, 0), (-1, 0), (0, 1), (0, -1)}

/-- One move: the soldier at `a` jumps over `a + v` into the empty cell `a + v + v`. -/
inductive Jump : Finset Pos → Finset Pos → Prop
  | mk (S : Finset Pos) (a v : Pos) (hv : v ∈ dirs)
      (ha : a ∈ S) (hc : a + v ∈ S) (hb : a + v + v ∉ S) :
      Jump S (insert (a + v + v) ((S.erase a).erase (a + v)))

/-! ### Jumps never increase weight -/

/-- A unit step changes the distance to any target by exactly one. -/
lemma mdist_step (c p v : Pos) (hv : v ∈ dirs) :
    mdist c (p + v) = mdist c p + 1 ∨ mdist c p = mdist c (p + v) + 1 := by
  simp only [dirs, Finset.mem_insert, Finset.mem_singleton] at hv
  rcases hv with rfl | rfl | rfl | rfl <;>
    simp only [mdist, Prod.fst_add, Prod.snd_add] <;> omega

/-- The arithmetic heart: for three collinear adjacent cells, `ω^k ≤ ω^n + ω^m`,
with equality exactly in the "jump toward the target" case, via `ω² + ω = 1`. -/
lemma pow_step (n m k : ℕ) (h1 : m = n + 1 ∨ n = m + 1) (h2 : k = m + 1 ∨ m = k + 1) :
    ω ^ k ≤ ω ^ n + ω ^ m := by
  have h0 := ω_pos
  have hl := ω_lt_one
  rcases h2 with rfl | rfl
  · -- landing cell is farther than the jumped cell
    have hm : 0 < ω ^ m := pow_pos h0 m
    have hn : 0 ≤ ω ^ n := (pow_pos h0 n).le
    rw [pow_succ]
    nlinarith
  · rcases h1 with h | h
    · -- jumper and landing cell are equidistant
      have e : n = k := by omega
      rw [e]
      have := (pow_pos h0 (k + 1)).le
      linarith
    · -- jump straight toward the target: weight is conserved
      subst h
      have e : ω ^ (k + 1 + 1) + ω ^ (k + 1) = ω ^ k * (ω ^ 2 + ω) := by ring
      rw [ω_sq_add, mul_one] at e
      linarith

lemma w_jump (c a v : Pos) (hv : v ∈ dirs) : w c (a + v + v) ≤ w c a + w c (a + v) := by
  unfold w
  exact pow_step _ _ _ (mdist_step c a v hv) (mdist_step c (a + v) v hv)

lemma W_jump (c : Pos) {S T : Finset Pos} (h : Jump S T) : W c T ≤ W c S := by
  rcases h with ⟨a, v, hv, ha, hc, hb⟩
  have hne : a + v ≠ a := by
    intro h
    have := mdist_step c a v hv
    rw [h] at this
    omega
  have hc' : a + v ∈ S.erase a := Finset.mem_erase.2 ⟨hne, hc⟩
  have hb' : a + v + v ∉ (S.erase a).erase (a + v) :=
    fun h => hb (Finset.mem_of_mem_erase (Finset.mem_of_mem_erase h))
  unfold W
  rw [Finset.sum_insert hb', ← Finset.add_sum_erase S (w c) ha,
    ← Finset.add_sum_erase (S.erase a) (w c) hc']
  have := w_jump c a v hv
  linarith

lemma W_reach (c : Pos) {S T : Finset Pos} (h : Relation.ReflTransGen Jump S T) :
    W c T ≤ W c S := by
  induction h with
  | refl => exact le_rfl
  | tail _ hj ih => exact (W_jump c hj).trans ih

/-! ### Every finite army in the half-plane weighs strictly less than 1 -/

/-- Row factor: `∑_{|x - t| ≤ N} ω^|x - t|`. -/
noncomputable def A (t : ℤ) (N : ℕ) : ℝ :=
  ∑ x ∈ Finset.Icc (t - N) (t + N), ω ^ (x - t).natAbs

/-- Column factor: `∑_{-N ≤ y ≤ 0} ω^|y - r|`. -/
noncomputable def B (r : ℤ) (N : ℕ) : ℝ :=
  ∑ y ∈ Finset.Icc (-(N : ℤ)) 0, ω ^ (y - r).natAbs

lemma A_succ (t : ℤ) (N : ℕ) : A t (N + 1) = A t N + 2 * ω ^ (N + 1) := by
  have hset : Finset.Icc (t - ((N : ℤ) + 1)) (t + ((N : ℤ) + 1))
      = insert (t - ((N : ℤ) + 1))
          (insert (t + ((N : ℤ) + 1)) (Finset.Icc (t - N) (t + N))) := by
    ext x; simp only [Finset.mem_Icc, Finset.mem_insert]; omega
  unfold A
  push_cast
  rw [hset, Finset.sum_insert, Finset.sum_insert]
  · have h1 : (t - ((N : ℤ) + 1) - t).natAbs = N + 1 := by omega
    have h2 : (t + ((N : ℤ) + 1) - t).natAbs = N + 1 := by omega
    rw [h1, h2]; ring
  all_goals (simp only [Finset.mem_Icc, Finset.mem_insert]; omega)

lemma A_closed (t : ℤ) (N : ℕ) : (1 - ω) * A t N = 1 + ω - 2 * ω ^ (N + 1) := by
  induction N with
  | zero => simp [A]; ring
  | succ n ih => rw [A_succ, mul_add, ih]; ring

lemma B_succ (r : ℤ) (hr : 0 ≤ r) (N : ℕ) :
    B r (N + 1) = B r N + ω ^ (r.natAbs + (N + 1)) := by
  have hset : Finset.Icc (-((N : ℤ) + 1)) 0
      = insert (-((N : ℤ) + 1)) (Finset.Icc (-(N : ℤ)) 0) := by
    ext x; simp only [Finset.mem_Icc, Finset.mem_insert]; omega
  unfold B
  push_cast
  rw [hset, Finset.sum_insert]
  · have h1 : (-((N : ℤ) + 1) - r).natAbs = r.natAbs + (N + 1) := by omega
    rw [h1]; ring
  · simp only [Finset.mem_Icc]; omega

lemma B_closed (r : ℤ) (hr : 0 ≤ r) (N : ℕ) :
    (1 - ω) * B r N = ω ^ r.natAbs - ω ^ (r.natAbs + (N + 1)) := by
  induction N with
  | zero => simp [B]; ring
  | succ n ih => rw [B_succ r hr, mul_add, ih]; ring

/-- A box of the half-plane factors as (row sum) × (column sum). -/
lemma W_box (c : Pos) (N : ℕ) :
    W c (Finset.Icc (c.1 - N) (c.1 + N) ×ˢ Finset.Icc (-(N : ℤ)) 0) = A c.1 N * B c.2 N := by
  unfold W A B
  rw [Finset.sum_product, Finset.sum_mul_sum]
  refine Finset.sum_congr rfl fun x _ => Finset.sum_congr rfl fun y _ => ?_
  simp only [w, mdist, pow_add]

/-- Any box has weight `< 1`. The limit is exactly `(1+ω)/(1-ω) · ω⁵/(1-ω) = 1`,
so the strict inequality is where finiteness enters. -/
lemma AB_lt_one (t r : ℤ) (hr : 5 ≤ r) (N : ℕ) : A t N * B r N < 1 := by
  have hω := ω_pos
  have hω1 := ω_lt_one
  have h1 : 1 - ω = ω ^ 2 := by linarith [ω_sq_add]
  have hA := A_closed t N
  have hB := B_closed r (by omega) N
  rw [h1] at hA hB
  have hA0 : 0 ≤ A t N := Finset.sum_nonneg fun _ _ => pow_nonneg hω.le _
  have hB0 : 0 ≤ B r N := Finset.sum_nonneg fun _ _ => pow_nonneg hω.le _
  have hu : 0 < ω ^ (N + 1) := pow_pos hω _
  have hv : 0 < ω ^ (r.natAbs + (N + 1)) := pow_pos hω _
  have h5 : ω ^ r.natAbs ≤ ω ^ 5 := pow_le_pow_of_le_one hω.le hω1.le (by omega)
  have key : (ω ^ 2 * A t N) * (ω ^ 2 * B r N) < (1 + ω) * ω ^ 5 :=
    calc (ω ^ 2 * A t N) * (ω ^ 2 * B r N) < (1 + ω) * ω ^ r.natAbs :=
          mul_lt_mul'' (by linarith) (by linarith)
            (mul_nonneg (by positivity) hA0) (mul_nonneg (by positivity) hB0)
      _ ≤ (1 + ω) * ω ^ 5 := mul_le_mul_of_nonneg_left h5 (by linarith)
  have h4 : (1 + ω) * ω ^ 5 = ω ^ 4 := by linear_combination ω ^ 4 * ω_sq_add
  have h4pos : 0 < ω ^ 4 := pow_pos hω 4
  have : ω ^ 4 * (A t N * B r N) < ω ^ 4 * 1 :=
    calc ω ^ 4 * (A t N * B r N) = (ω ^ 2 * A t N) * (ω ^ 2 * B r N) := by ring
      _ < (1 + ω) * ω ^ 5 := key
      _ = ω ^ 4 * 1 := by rw [h4, mul_one]
  exact lt_of_mul_lt_mul_left this h4pos.le

lemma W_initial_lt_one (c : Pos) (hc : 5 ≤ c.2) (S : Finset Pos) (hS : ∀ p ∈ S, p.2 ≤ 0) :
    W c S < 1 := by
  obtain ⟨N, hN⟩ : ∃ N : ℕ, ∀ p ∈ S, (p.1 - c.1).natAbs + p.2.natAbs ≤ N :=
    ⟨∑ p ∈ S, ((p.1 - c.1).natAbs + p.2.natAbs), fun p hp =>
      Finset.single_le_sum (f := fun p : Pos => (p.1 - c.1).natAbs + p.2.natAbs)
        (fun _ _ => Nat.zero_le _) hp⟩
  have hsub : S ⊆ Finset.Icc (c.1 - N) (c.1 + N) ×ˢ Finset.Icc (-(N : ℤ)) 0 := by
    intro p hp
    have h1 := hN p hp
    have h2 := hS p hp
    simp only [Finset.mem_product, Finset.mem_Icc]
    omega
  calc W c S ≤ W c (Finset.Icc (c.1 - N) (c.1 + N) ×ˢ Finset.Icc (-(N : ℤ)) 0) :=
        Finset.sum_le_sum_of_subset_of_nonneg hsub (fun _ _ _ => w_nonneg _ _)
    _ = A c.1 N * B c.2 N := W_box c N
    _ < 1 := AB_lt_one c.1 c.2 hc N

/-! ### The theorem -/

/-- **Conway's Soldiers.** Starting from any finite army in the half-plane `y ≤ 0`,
no finite sequence of jumps puts a soldier on row 5 or above. -/
theorem conway_soldiers (S₀ : Finset Pos) (hS₀ : ∀ p ∈ S₀, p.2 ≤ 0)
    (S : Finset Pos) (hS : Relation.ReflTransGen Jump S₀ S) : ∀ p ∈ S, p.2 < 5 := by
  intro c hc
  by_contra hrow'
  have hrow : 5 ≤ c.2 := not_lt.mp hrow'
  have h1 : W c S < 1 := (W_reach c hS).trans_lt (W_initial_lt_one c hrow S₀ hS₀)
  have h2 : w c c ≤ W c S := Finset.single_le_sum (fun p _ => w_nonneg c p) hc
  have h3 : w c c = 1 := by simp [w, mdist]
  linarith

/-- Sanity check that the move relation isn't vacuous: two soldiers reach row 1. -/
example : Relation.ReflTransGen Jump {(0, -1), (0, 0)} {(0, 1)} := by
  have h := Jump.mk {(0, -1), (0, 0)} (0, -1) (0, 1) (by decide) (by decide) (by decide)
    (by decide)
  have e : insert ((0, -1) + (0, 1) + (0, 1) : Pos)
      ((({(0, -1), (0, 0)} : Finset Pos).erase (0, -1)).erase ((0, -1) + (0, 1)))
      = {(0, 1)} := by decide
  rw [e] at h
  exact Relation.ReflTransGen.single h


/-! ## Part 2: Conway's Soldiers on a board of finite width

The board is the vertical strip of columns `0, …, w - 1`, unbounded above and below.
A finite army starts at or below row 0, and every jump must land on the board.

**Theorem.** The highest reachable row is
`1, 1, 3, 3, 4, 4, 4, …` for widths `w = 1, 2, 3, 4, 5, 6, …`.

* Width ≤ 2: a sideways jump needs three columns, so each column is a one-dimensional
  game. A Conway weight living on the target's column alone shows row 2 is unreachable.
* Width ≤ 4: an army confined to 4 columns has total weight `< (2 + ω) ω² = 1` against
  any target on row 4, even if play spreads beyond those columns. The bound is exactly
  1, as in Conway's original, so finiteness of the army is essential.
* Any width: row 5 is unreachable by Part 1.
* Constructions, checked by computation: width 1 reaches row 1 (2 soldiers), width 3
  reaches row 3 (a full 3×3 block plus one soldier), width 5 reaches row 4 (a full 5×4
  block plus one soldier).
-/

/-- Cell `p` lies on the board of width `w` (columns `0, …, w - 1`). -/
abbrev InStrip (w : ℕ) (p : Pos) : Prop := 0 ≤ p.1 ∧ p.1 < w

/-- A move on the width-`w` board: a jump after which every soldier is on the board. -/
abbrev StripJump (w : ℕ) (S T : Finset Pos) : Prop := Jump S T ∧ ∀ p ∈ T, InStrip w p

/-- Row `h` is reachable on the width-`w` board. -/
def Reachable (w h : ℕ) : Prop :=
  ∃ S₀ S : Finset Pos, (∀ p ∈ S₀, InStrip w p ∧ p.2 ≤ 0) ∧
    Relation.ReflTransGen (StripJump w) S₀ S ∧ ∃ p ∈ S, (h : ℤ) ≤ p.2

/-- The highest reachable row on the board of width `w`. -/
def maxRow : ℕ → ℕ
  | 0 => 0
  | 1 => 1
  | 2 => 1
  | 3 => 3
  | 4 => 3
  | _ => 4

/-- Any weight satisfying the jump inequality is non-increasing under a jump. -/
lemma sum_jump_le (f : Pos → ℝ) {S : Finset Pos} {a v : Pos} (hv : v ∈ dirs)
    (ha : a ∈ S) (hc : a + v ∈ S) (hb : a + v + v ∉ S)
    (hf : f (a + v + v) ≤ f a + f (a + v)) :
    ∑ p ∈ insert (a + v + v) ((S.erase a).erase (a + v)), f p ≤ ∑ p ∈ S, f p := by
  have hne : a + v ≠ a := by
    intro h
    have := mdist_step 0 a v hv
    rw [h] at this
    omega
  have hc' : a + v ∈ S.erase a := Finset.mem_erase.2 ⟨hne, hc⟩
  have hb' : a + v + v ∉ (S.erase a).erase (a + v) :=
    fun h => hb (Finset.mem_of_mem_erase (Finset.mem_of_mem_erase h))
  rw [Finset.sum_insert hb', ← Finset.add_sum_erase S f ha,
    ← Finset.add_sum_erase (S.erase a) f hc']
  linarith

/-! ### Width ≤ 4: row 4 is unreachable -/

lemma ω_sq_eq : ω ^ 2 = 1 - ω := by linear_combination ω_sq_add

lemma ω_cube_eq : ω ^ 3 = 2 * ω - 1 := by linear_combination (ω - 1) * ω_sq_add

/-- Four adjacent columns carry total column weight at most `2 + ω = φ²`. -/
lemma colsum4_le (t : ℤ) : ∑ k ∈ Finset.range 4, ω ^ ((k : ℤ) - t).natAbs ≤ 2 + ω := by
  have h0 := ω_pos
  have h1 := ω_lt_one
  have hsq := ω_sq_eq
  have hcube := ω_cube_eq
  have key : ∀ k n : ℕ, k ≤ n → ω ^ n ≤ ω ^ k :=
    fun k n h => pow_le_pow_of_le_one h0.le h1.le h
  simp only [Finset.sum_range_succ, Finset.sum_range_zero, zero_add, Nat.cast_zero,
    Nat.cast_one, Nat.cast_ofNat]
  rcases le_or_gt t 0 with ht | ht
  · have e0 := key 0 ((0 - t).natAbs) (by omega)
    have e1 := key 1 ((1 - t).natAbs) (by omega)
    have e2 := key 2 ((2 - t).natAbs) (by omega)
    have e3 := key 3 ((3 - t).natAbs) (by omega)
    simp only [pow_zero, pow_one] at e0 e1
    linarith
  rcases le_or_gt 3 t with ht' | ht'
  · have e0 := key 3 ((0 - t).natAbs) (by omega)
    have e1 := key 2 ((1 - t).natAbs) (by omega)
    have e2 := key 1 ((2 - t).natAbs) (by omega)
    have e3 := key 0 ((3 - t).natAbs) (by omega)
    simp only [pow_zero, pow_one] at e2 e3
    linarith
  · interval_cases t <;> norm_num <;> linarith

lemma W_initial_four (c : Pos) (hc : 4 ≤ c.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, 0 ≤ p.1 ∧ p.1 < 4 ∧ p.2 ≤ 0) : W c S < 1 := by
  obtain ⟨N, hN⟩ : ∃ N : ℕ, ∀ p ∈ S, p.2.natAbs ≤ N :=
    ⟨∑ p ∈ S, p.2.natAbs, fun p hp =>
      Finset.single_le_sum (f := fun p : Pos => p.2.natAbs) (fun _ _ => Nat.zero_le _) hp⟩
  have hsub : S ⊆ (Finset.range 4).image (fun k : ℕ => (k : ℤ)) ×ˢ Finset.Icc (-(N : ℤ)) 0 := by
    intro p hp
    obtain ⟨h1, h2, h3⟩ := hS p hp
    have h4 := hN p hp
    simp only [Finset.mem_product, Finset.mem_Icc, Finset.mem_image, Finset.mem_range]
    exact ⟨⟨p.1.toNat, by omega, by omega⟩, by omega, h3⟩
  set S4 := ∑ k ∈ Finset.range 4, ω ^ ((k : ℤ) - c.1).natAbs with hS4
  have hbox : W c ((Finset.range 4).image (fun k : ℕ => (k : ℤ)) ×ˢ Finset.Icc (-(N : ℤ)) 0)
      = S4 * B c.2 N := by
    unfold W B
    rw [Finset.sum_product, hS4, Finset.sum_mul_sum,
      Finset.sum_image (fun _ _ _ _ h => by exact_mod_cast h)]
    refine Finset.sum_congr rfl fun k _ => Finset.sum_congr rfl fun y _ => ?_
    simp only [w, mdist, pow_add]
  have hω := ω_pos
  have hω1 := ω_lt_one
  have hcol : S4 ≤ 2 + ω := colsum4_le c.1
  have hB := B_closed c.2 (by omega) N
  have hB0 : 0 ≤ B c.2 N := Finset.sum_nonneg fun _ _ => pow_nonneg hω.le _
  have hv : 0 < ω ^ (c.2.natAbs + (N + 1)) := pow_pos hω _
  have h4 : ω ^ c.2.natAbs ≤ ω ^ 4 := pow_le_pow_of_le_one hω.le hω1.le (by omega)
  have hkey : (2 + ω) * ω ^ 4 = ω ^ 2 * 1 := by
    linear_combination ω ^ 2 * (ω + 1) * ω_sq_add
  have e1 : ω ^ 2 * B c.2 N < ω ^ c.2.natAbs := by
    have : (1 - ω) * B c.2 N = ω ^ 2 * B c.2 N := by rw [ω_sq_eq]
    linarith
  have hlt : ω ^ 2 * (S4 * B c.2 N) < ω ^ 2 * 1 :=
    calc ω ^ 2 * (S4 * B c.2 N) = S4 * (ω ^ 2 * B c.2 N) := by ring
      _ ≤ (2 + ω) * (ω ^ 2 * B c.2 N) :=
          mul_le_mul_of_nonneg_right hcol (mul_nonneg (by positivity) hB0)
      _ < (2 + ω) * ω ^ c.2.natAbs := mul_lt_mul_of_pos_left e1 (by linarith)
      _ ≤ (2 + ω) * ω ^ 4 := mul_le_mul_of_nonneg_left h4 (by linarith)
      _ = ω ^ 2 * 1 := hkey
  calc W c S ≤ W c ((Finset.range 4).image (fun k : ℕ => (k : ℤ)) ×ˢ Finset.Icc (-(N : ℤ)) 0) :=
        Finset.sum_le_sum_of_subset_of_nonneg hsub (fun _ _ _ => w_nonneg _ _)
    _ = S4 * B c.2 N := hbox
    _ < 1 := lt_of_mul_lt_mul_left hlt (by positivity)

/-- An army starting in 4 adjacent columns never reaches row 4, even on the unbounded board. -/
theorem four_columns (S₀ : Finset Pos) (hS₀ : ∀ p ∈ S₀, 0 ≤ p.1 ∧ p.1 < 4 ∧ p.2 ≤ 0)
    (S : Finset Pos) (hS : Relation.ReflTransGen Jump S₀ S) : ∀ p ∈ S, p.2 < 4 := by
  intro c hc
  by_contra hrow'
  have hrow : 4 ≤ c.2 := not_lt.mp hrow'
  have h1 : W c S < 1 := (W_reach c hS).trans_lt (W_initial_four c hrow S₀ hS₀)
  have h2 : w c c ≤ W c S := Finset.single_le_sum (fun p _ => w_nonneg c p) hc
  have h3 : w c c = 1 := by simp [w, mdist]
  linarith

/-! ### Width ≤ 2: row 2 is unreachable -/

/-- A Conway weight living only on the target's column. -/
noncomputable def cw (c p : Pos) : ℝ := if p.1 = c.1 then ω ^ (p.2 - c.2).natAbs else 0

noncomputable def CW (c : Pos) (S : Finset Pos) : ℝ := ∑ p ∈ S, cw c p

lemma cw_nonneg (c p : Pos) : 0 ≤ cw c p := by
  unfold cw; split_ifs
  · exact pow_nonneg ω_pos.le _
  · exact le_rfl

/-- On a board at most 2 wide there are no sideways jumps, so the column weight obeys
the jump inequality. -/
lemma cw_jump (w : ℕ) (hw : w ≤ 2) (c a v : Pos) (hv : v ∈ dirs)
    (ha : InStrip w a) (hb : InStrip w (a + v + v)) :
    cw c (a + v + v) ≤ cw c a + cw c (a + v) := by
  simp only [dirs, Finset.mem_insert, Finset.mem_singleton] at hv
  rcases hv with rfl | rfl | rfl | rfl
  · exfalso; simp only [InStrip, Prod.fst_add] at ha hb; omega
  · exfalso; simp only [InStrip, Prod.fst_add] at ha hb; omega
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

lemma CW_reach (w : ℕ) (hw : w ≤ 2) (c : Pos) {S₀ S : Finset Pos}
    (h0 : ∀ p ∈ S₀, InStrip w p) (h : Relation.ReflTransGen (StripJump w) S₀ S) :
    (∀ p ∈ S, InStrip w p) ∧ CW c S ≤ CW c S₀ := by
  induction h with
  | refl => exact ⟨h0, le_rfl⟩
  | tail _ hj ih =>
    obtain ⟨hstrip, hle⟩ := ih
    obtain ⟨hjump, hT⟩ := hj
    refine ⟨hT, le_trans ?_ hle⟩
    rcases hjump with ⟨a, v, hv, ha, hc, hb⟩
    exact sum_jump_le (cw c) hv ha hc hb
      (cw_jump w hw c a v hv (hstrip a ha) (hT _ (Finset.mem_insert_self _ _)))

lemma CW_initial (c : Pos) (hc : 2 ≤ c.2) (S : Finset Pos) (hS : ∀ p ∈ S, p.2 ≤ 0) :
    CW c S < 1 := by
  obtain ⟨N, hN⟩ : ∃ N : ℕ, ∀ p ∈ S, p.2.natAbs ≤ N :=
    ⟨∑ p ∈ S, p.2.natAbs, fun p hp =>
      Finset.single_le_sum (f := fun p : Pos => p.2.natAbs) (fun _ _ => Nat.zero_le _) hp⟩
  have h1 : CW c S = ∑ p ∈ S.filter (fun p => p.1 = c.1), ω ^ (p.2 - c.2).natAbs := by
    unfold CW cw; rw [Finset.sum_filter]
  have h2 : ∑ p ∈ S.filter (fun p => p.1 = c.1), ω ^ (p.2 - c.2).natAbs
      = ∑ y ∈ (S.filter (fun p => p.1 = c.1)).image Prod.snd, ω ^ (y - c.2).natAbs := by
    rw [Finset.sum_image]
    intro p hp q hq hpq
    simp only [Finset.mem_coe, Finset.mem_filter] at hp hq
    exact Prod.ext (hp.2.trans hq.2.symm) hpq
  have h3 : (S.filter (fun p => p.1 = c.1)).image Prod.snd ⊆ Finset.Icc (-(N : ℤ)) 0 := by
    intro y hy
    simp only [Finset.mem_image, Finset.mem_filter] at hy
    obtain ⟨p, ⟨hp, _⟩, rfl⟩ := hy
    have := hN p hp
    have := hS p hp
    simp only [Finset.mem_Icc]
    omega
  have h4 : ∑ y ∈ (S.filter (fun p => p.1 = c.1)).image Prod.snd, ω ^ (y - c.2).natAbs
      ≤ B c.2 N :=
    Finset.sum_le_sum_of_subset_of_nonneg h3 (fun _ _ _ => pow_nonneg ω_pos.le _)
  have hω := ω_pos
  have hω1 := ω_lt_one
  have hB := B_closed c.2 (by omega) N
  have hv : 0 < ω ^ (c.2.natAbs + (N + 1)) := pow_pos hω _
  have hr : ω ^ c.2.natAbs ≤ ω ^ 2 := pow_le_pow_of_le_one hω.le hω1.le (by omega)
  have hBlt : ω ^ 2 * B c.2 N < ω ^ 2 * 1 := by
    have : (1 - ω) * B c.2 N = ω ^ 2 * B c.2 N := by rw [ω_sq_eq]
    linarith
  have hB1 : B c.2 N < 1 := lt_of_mul_lt_mul_left hBlt (by positivity)
  rw [h1, h2]
  linarith

/-- On a board of width at most 2, no soldier ever reaches row 2. -/
theorem two_columns (w : ℕ) (hw : w ≤ 2) (S₀ : Finset Pos)
    (hS₀ : ∀ p ∈ S₀, InStrip w p ∧ p.2 ≤ 0) (S : Finset Pos)
    (hS : Relation.ReflTransGen (StripJump w) S₀ S) : ∀ p ∈ S, p.2 < 2 := by
  intro c hc
  by_contra hrow'
  have hrow : 2 ≤ c.2 := not_lt.mp hrow'
  have h1 : CW c S < 1 :=
    (CW_reach w hw c (fun p hp => (hS₀ p hp).1) hS).2.trans_lt
      (CW_initial c hrow S₀ fun p hp => (hS₀ p hp).2)
  have h2 : cw c c ≤ CW c S := Finset.single_le_sum (fun p _ => cw_nonneg c p) hc
  have h3 : cw c c = 1 := by simp [cw]
  linarith

/-! ### Constructions -/

/-- Play move `(a, v)` on the width-`w` board, if it is legal. -/
def stepOn (w : ℕ) (S : Finset Pos) (m : Pos × Pos) : Option (Finset Pos) :=
  if m.2 ∈ dirs ∧ m.1 ∈ S ∧ m.1 + m.2 ∈ S ∧ m.1 + m.2 + m.2 ∉ S ∧
      0 ≤ (m.1 + m.2 + m.2).1 ∧ (m.1 + m.2 + m.2).1 < w then
    some (insert (m.1 + m.2 + m.2) ((S.erase m.1).erase (m.1 + m.2)))
  else none

/-- Play a list of moves, failing if any is illegal. -/
def runOn (w : ℕ) : Finset Pos → List (Pos × Pos) → Option (Finset Pos)
  | S, [] => some S
  | S, m :: ms => (stepOn w S m).bind (fun T => runOn w T ms)

lemma runOn_sound (w : ℕ) : ∀ (ms : List (Pos × Pos)) (S T : Finset Pos),
    (∀ p ∈ S, InStrip w p) → runOn w S ms = some T →
      Relation.ReflTransGen (StripJump w) S T
  | [], S, T, _, h => by
    simp only [runOn, Option.some.injEq] at h
    subst h
    exact .refl
  | m :: ms, S, T, hS, h => by
    simp only [runOn] at h
    unfold stepOn at h
    split_ifs at h with hm
    · obtain ⟨hv, ha, hc, hb, hlo, hhi⟩ := hm
      have hstrip : ∀ p ∈ insert (m.1 + m.2 + m.2) ((S.erase m.1).erase (m.1 + m.2)),
          InStrip w p := by
        intro p hp
        rcases Finset.mem_insert.1 hp with rfl | hp
        · exact ⟨hlo, hhi⟩
        · exact hS p (Finset.mem_of_mem_erase (Finset.mem_of_mem_erase hp))
      have hj : StripJump w S (insert (m.1 + m.2 + m.2) ((S.erase m.1).erase (m.1 + m.2))) :=
        ⟨Jump.mk S m.1 m.2 hv ha hc hb, hstrip⟩
      exact Relation.ReflTransGen.head hj (runOn_sound w ms _ T hstrip (by simpa using h))
    · simp at h

/-- Plays of a smaller game are plays of a larger one. -/
lemma rtg_mono {r q : Finset Pos → Finset Pos → Prop} {a b : Finset Pos}
    (hab : Relation.ReflTransGen r a b) (h : ∀ x y, r x y → q x y) :
    Relation.ReflTransGen q a b := by
  induction hab with
  | refl => exact .refl
  | tail _ hbc ih => exact ih.tail (h _ _ hbc)

lemma Reachable.mono {w w' h h' : ℕ} (hw : w ≤ w') (hh : h' ≤ h) (H : Reachable w h) :
    Reachable w' h' := by
  obtain ⟨S₀, S, h0, hplay, p, hp, hph⟩ := H
  have hw' : (w : ℤ) ≤ w' := by exact_mod_cast hw
  refine ⟨S₀, S, fun q hq => ⟨⟨(h0 q hq).1.1, lt_of_lt_of_le (h0 q hq).1.2 hw'⟩, (h0 q hq).2⟩,
    rtg_mono hplay (fun _ _ hj => ⟨hj.1, fun q hq =>
      ⟨(hj.2 q hq).1, lt_of_lt_of_le (hj.2 q hq).2 hw'⟩⟩), p, hp, ?_⟩
  have : (h' : ℤ) ≤ h := by exact_mod_cast hh
  omega

/-- Width 1, row 1: two soldiers. -/
def army1 : Finset Pos := {(0, -1), (0, 0)}
def play1 : List (Pos × Pos) := [((0, -1), (0, 1))]

lemma reach_1_1 : Reachable 1 1 :=
  ⟨army1, {(0, 1)}, by decide,
    runOn_sound 1 play1 army1 _ (fun p hp => ((by decide : ∀ p ∈ army1, InStrip 1 p) p hp))
      (by decide),
    (0, 1), by decide, by norm_num⟩

/-- Width 3, row 3: a full 3×3 block plus one soldier (10 soldiers). -/
def army3 : Finset Pos :=
  {(0, 0), (1, 0), (2, 0), (0, -1), (1, -1), (2, -1), (0, -2), (1, -2), (2, -2), (0, -3)}
def play3 : List (Pos × Pos) :=
  [((0, -1), (0, 1)), ((0, -3), (0, 1)), ((2, -2), (-1, 0)), ((0, -2), (0, 1)),
   ((0, 0), (0, 1)), ((2, 0), (-1, 0)), ((2, -1), (-1, 0)), ((0, -1), (0, 1)),
   ((0, 1), (0, 1))]

lemma reach_3_3 : Reachable 3 3 :=
  ⟨army3, {(0, 3)}, by decide,
    runOn_sound 3 play3 army3 _ (fun p hp => ((by decide : ∀ p ∈ army3, InStrip 3 p) p hp))
      (by decide),
    (0, 3), by decide, by norm_num⟩

/-- Width 5, row 4: a full 5×4 block plus one soldier (21 soldiers). -/
def army5 : Finset Pos :=
  {(0, 0), (1, 0), (2, 0), (3, 0), (4, 0), (0, -1), (1, -1), (2, -1), (3, -1), (4, -1),
   (0, -2), (1, -2), (2, -2), (3, -2), (4, -2), (0, -3), (1, -3), (2, -3), (3, -3), (4, -3),
   (2, -4)}
def play5 : List (Pos × Pos) :=
  [((2, -1), (0, 1)), ((2, -3), (0, 1)), ((4, -3), (-1, 0)), ((2, -4), (0, 1)),
   ((0, -3), (1, 0)), ((4, 0), (-1, 0)), ((2, 0), (0, 1)), ((0, 0), (1, 0)),
   ((2, -1), (0, 1)), ((2, -3), (0, 1)), ((3, -2), (0, 1)), ((1, -2), (0, 1)),
   ((4, -2), (0, 1)), ((0, -2), (0, 1)), ((4, 0), (-1, 0)), ((2, 1), (0, 1)),
   ((2, -1), (0, 1)), ((0, 0), (1, 0)), ((2, 0), (0, 1)), ((2, 2), (0, 1))]

lemma reach_5_4 : Reachable 5 4 :=
  ⟨army5, {(2, 4)}, by decide,
    runOn_sound 5 play5 army5 _ (fun p hp => ((by decide : ∀ p ∈ army5, InStrip 5 p) p hp))
      (by decide),
    (2, 4), by decide, by norm_num⟩

/-! ### The theorem -/

/-- **Conway's Soldiers on a strip.** On the board of width `w ≥ 1`, row `h` is reachable
by a finite army starting at or below row 0 iff `h ≤ maxRow w`; that is, the highest
reachable row is `1, 1, 3, 3, 4, 4, …` for `w = 1, 2, 3, 4, 5, 6, …`. -/
theorem strip_soldiers (w : ℕ) (hw : 1 ≤ w) (h : ℕ) : Reachable w h ↔ h ≤ maxRow w := by
  constructor
  · rintro ⟨S₀, S, h0, hplay, p, hp, hph⟩
    by_contra hcon
    rcases (show w ≤ 2 ∨ (3 ≤ w ∧ w ≤ 4) ∨ 5 ≤ w by omega) with hw2 | ⟨hw3, hw4⟩ | hw5
    · have hm : maxRow w = 1 := by interval_cases w <;> rfl
      have := two_columns w hw2 S₀ h0 S hplay p hp
      omega
    · have hm : maxRow w = 3 := by interval_cases w <;> rfl
      have := four_columns S₀
        (fun q hq => ⟨(h0 q hq).1.1, by have := (h0 q hq).1.2; omega, (h0 q hq).2⟩) S
        (rtg_mono hplay fun _ _ hj => hj.1) p hp
      omega
    · have hm : maxRow w = 4 := by
        obtain ⟨k, rfl⟩ : ∃ k, w = k + 5 := ⟨w - 5, by omega⟩
        rfl
      have := conway_soldiers S₀ (fun q hq => (h0 q hq).2) S
        (rtg_mono hplay fun _ _ hj => hj.1) p hp
      omega
  · intro hh
    rcases (show w ≤ 2 ∨ (3 ≤ w ∧ w ≤ 4) ∨ 5 ≤ w by omega) with hw2 | ⟨hw3, hw4⟩ | hw5
    · have hm : maxRow w = 1 := by interval_cases w <;> rfl
      exact reach_1_1.mono (by omega) (by omega)
    · have hm : maxRow w = 3 := by interval_cases w <;> rfl
      exact reach_3_3.mono (by omega) (by omega)
    · have hm : maxRow w = 4 := by
        obtain ⟨k, rfl⟩ : ∃ k, w = k + 5 := ⟨w - 5, by omega⟩
        rfl
      exact reach_5_4.mono (by omega) (by omega)

end ConwaySoldiers

#print axioms ConwaySoldiers.conway_soldiers
#print axioms ConwaySoldiers.strip_soldiers
