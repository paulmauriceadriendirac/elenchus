import ConwayMinArmies

/-!
# Conway's Soldiers on the unbounded board: row 4 needs exactly 20 soldiers

* `twenty_needed`: on the unbounded board, no army of 19 or fewer soldiers in the half-plane
  `y ≤ 0` puts a soldier on row 4 or higher.
* `min_army_unbounded`: 20 soldiers suffice, so the minimum is exactly 20.
* `minArmy_wide`: on every board of width `w ≥ 7` the minimum is 20. With `min_army_table` this
  settles every width.

The value 20 is known (Berlekamp, Conway and Guy, *Winning Ways*; Bell, Hirschberg and
Guerrero-Garcia 2007). The proof below is the part that may be new: it is short enough to check
by hand.

**Proof.** Take the target at `(0, 4)`, let `d` be the Manhattan distance to it, and weigh a cell
`ω^d`.

1. *Zero slack.* The 19 best cells of the half-plane weigh exactly 1, the weight of the target. So
   a 19-soldier army that reaches the target weighs exactly 1 throughout the play. Hence it
   consists of the 16 cells with `d ≤ 7` (`core`) and 3 of the 9 cells with `d = 8` (`ring`), and
   every jump goes straight toward the target.
2. *A second weight.* The table `q` below satisfies `q(landing) ≤ q(jumper) + q(jumped)` for every
   jump straight toward the target. It gives the target 42 and the core 38. On the ring it is 0 in
   the left half and the middle, and at most 3 in the right half.
3. *Pigeonhole.* Three ring cells include at most one in the right half or at most one in the left
   half. After a reflection we may assume the former, so the army has `q ≤ 38 + 3 = 41 < 42`.

`q` is not a product of a column weight and a row weight, and it is not symmetric. No single weight
excludes all 84 candidate armies at once: that linear program has optimum exactly 1. One asymmetric
weight together with its mirror image does (`scripts/conway_level4/pagoda_family.py`).
-/

open Finset

set_option linter.unusedSectionVars false
set_option linter.unusedSimpArgs false
set_option linter.deprecated false
set_option linter.unusedVariables false

namespace ConwaySoldiers

namespace Level4

/-! ## Symmetries of the unbounded board -/

/-- An injective map of the board that sends unit steps to unit steps maps jumps to jumps. -/
lemma jump_map (f : Pos ↪ Pos) (g : Pos → Pos) (hg : ∀ v ∈ dirs, g v ∈ dirs)
    (hf : ∀ a v, f (a + v) = f a + g v) {S T : Finset Pos} (h : Jump S T) :
    Jump (S.map f) (T.map f) := by
  rcases h with ⟨a, v, hv, ha, hc, hb⟩
  have e : (insert (a + v + v) ((S.erase a).erase (a + v))).map f =
      insert (f a + g v + g v) (((S.map f).erase (f a)).erase (f a + g v)) := by
    rw [map_insert, map_erase, map_erase, hf, hf]
  rw [e]
  refine Jump.mk _ _ _ (hg v hv) (mem_map_of_mem f ha) ?_ ?_
  · rw [← hf]; exact mem_map_of_mem f hc
  · rw [← hf, ← hf, mem_map' f]; exact hb

lemma reach_map (f : Pos ↪ Pos) (g : Pos → Pos) (hg : ∀ v ∈ dirs, g v ∈ dirs)
    (hf : ∀ a v, f (a + v) = f a + g v) {S T : Finset Pos}
    (h : Relation.ReflTransGen Jump S T) :
    Relation.ReflTransGen Jump (S.map f) (T.map f) := by
  induction h with
  | refl => exact .refl
  | tail _ hj ih => exact ih.tail (jump_map f g hg hf hj)

/-- Horizontal translation by `-t`. -/
def shift (t : ℤ) : Pos ↪ Pos :=
  ⟨fun p => (p.1 - t, p.2), fun p q h => by
    simp only [Prod.mk.injEq] at h; ext <;> omega⟩

/-- Reflection in the vertical axis. -/
def mirror : Pos ↪ Pos :=
  ⟨fun p => (-p.1, p.2), fun p q h => by
    simp only [Prod.mk.injEq] at h; ext <;> omega⟩

@[simp] lemma shift_apply (t : ℤ) (p : Pos) : shift t p = (p.1 - t, p.2) := rfl
@[simp] lemma mirror_apply (p : Pos) : mirror p = (-p.1, p.2) := rfl

/-! ## The two weights -/

/-- The target. -/
abbrev tgt : Pos := (0, 4)

/-- The 16 cells of the half-plane at distance at most 7 from the target. -/
def core : Finset Pos :=
  {(0, 0), (-1, 0), (1, 0), (0, -1), (-2, 0), (2, 0), (-1, -1), (1, -1), (0, -2),
   (-3, 0), (3, 0), (-2, -1), (2, -1), (-1, -2), (1, -2), (0, -3)}

/-- The 9 cells of the half-plane at distance 8 from the target. -/
def ring : Finset Pos :=
  {(-4, 0), (-3, -1), (-2, -2), (-1, -3), (0, -4), (1, -3), (2, -2), (3, -1), (4, 0)}

/-- The left and right quarters of the ring. -/
def ringL : Finset Pos := {(-4, 0), (-3, -1), (-2, -2), (-1, -3)}
def ringR : Finset Pos := {(4, 0), (3, -1), (2, -2), (1, -3)}

/-- The second weight, row by row from `y = 4` down to `y = -4`; columns `x = -8, …, 8`. On
`x ≤ 0` it is twice the Fibonacci number `F(8 - d)`. -/
def table : List (List ℕ) :=
  [[0, 2, 2, 4, 6, 10, 16, 26, 42, 24, 18, 9, 9, 6, 3, 3, 0],
   [0, 0, 2, 2, 4,  6, 10, 16, 26, 15, 11, 6, 5, 2, 3, 0, 0],
   [0, 0, 0, 2, 2,  4,  6, 10, 16,  9,  7, 3, 4, 4, 0, 0, 0],
   [0, 0, 0, 0, 2,  2,  4,  6, 10,  6,  4, 3, 1, 2, 0, 0, 0],
   [0, 0, 0, 0, 0,  2,  2,  4,  6,  3,  3, 0, 3, 0, 0, 0, 0],
   [0, 0, 0, 0, 0,  0,  2,  2,  4,  3,  1, 3, 0, 0, 0, 0, 0],
   [0, 0, 0, 0, 0,  0,  0,  2,  2,  0,  2, 0, 0, 0, 0, 0, 0],
   [0, 0, 0, 0, 0,  0,  0,  0,  2,  3,  0, 0, 0, 0, 0, 0, 0],
   [0, 0, 0, 0, 0,  0,  0,  0,  0,  0,  0, 0, 0, 0, 0, 0, 0]]

def q (p : Pos) : ℕ := (table.getD (4 - p.2).toNat []).getD (p.1 + 8).toNat 0

/-- The cells that can matter: at most 8 steps from the target, and not above it. -/
abbrev InReg (p : Pos) : Prop := p.2 ≤ 4 ∧ mdist tgt p ≤ 8

/-- **`q` does not increase under jumps straight toward the target.** -/
lemma q_table : ∀ x ∈ Icc (-8 : ℤ) 8, ∀ y ∈ Icc (-4 : ℤ) 4, ∀ v ∈ dirs,
    mdist tgt (x, y) ≤ 8 → mdist tgt (x, y) = mdist tgt ((x, y) + v + v) + 2 →
      q ((x, y) + v + v) ≤ q (x, y) + q ((x, y) + v) ∧ ((x, y) + v + v : Pos).2 ≤ 4 := by
  decide +kernel

lemma q_jump {a v : Pos} (hv : v ∈ dirs) (ha : InReg a)
    (hd : mdist tgt a = mdist tgt (a + v + v) + 2) :
    q (a + v + v) ≤ q a + q (a + v) ∧ InReg (a + v + v) := by
  obtain ⟨x, y⟩ := a
  obtain ⟨hy, h8⟩ := ha
  have hx : x ∈ Icc (-8 : ℤ) 8 := by
    simp only [mdist] at h8; rw [Finset.mem_Icc]; omega
  have hy' : y ∈ Icc (-4 : ℤ) 4 := by
    simp only [mdist] at h8; simp only at hy; rw [Finset.mem_Icc]; omega
  obtain ⟨h1, h2⟩ := q_table x hx y hy' v hv h8 hd
  exact ⟨h1, h2, by omega⟩

/-! ## Zero slack forces jumps toward the target -/

/-- If a jump keeps the Conway weight, it goes straight toward the target. -/
lemma toward_of_eq (n m k : ℕ) (h1 : m = n + 1 ∨ n = m + 1) (h2 : k = m + 1 ∨ m = k + 1)
    (h : ω ^ n + ω ^ m ≤ ω ^ k) : n = k + 2 := by
  have h0 := ω_pos
  have hl := ω_lt_one
  rcases h2 with rfl | rfl
  · have hm : 0 < ω ^ m := pow_pos h0 m
    have hn : 0 < ω ^ n := pow_pos h0 n
    rw [pow_succ] at h
    nlinarith
  · rcases h1 with h' | h'
    · have e : n = k := by omega
      rw [e] at h
      have := pow_pos h0 (k + 1)
      linarith
    · omega

/-- Along a zero-slack jump, the region is preserved and `q` does not increase. -/
lemma step {S T : Finset Pos} (h : Jump S T) (hW : W tgt S ≤ W tgt T) (hS : ∀ p ∈ S, InReg p) :
    (∀ p ∈ T, InReg p) ∧ ∑ p ∈ T, q p ≤ ∑ p ∈ S, q p := by
  rcases h with ⟨a, v, hv, ha, hc, hb⟩
  have hne : a + v ≠ a := by
    intro h
    have := mdist_step tgt a v hv
    rw [h] at this
    omega
  have hc' : a + v ∈ S.erase a := mem_erase.2 ⟨hne, hc⟩
  have hb' : a + v + v ∉ (S.erase a).erase (a + v) :=
    fun h => hb (mem_of_mem_erase (mem_of_mem_erase h))
  unfold W at hW
  rw [sum_insert hb', ← add_sum_erase S (w tgt) ha, ← add_sum_erase (S.erase a) (w tgt) hc'] at hW
  have hd : mdist tgt a = mdist tgt (a + v + v) + 2 :=
    toward_of_eq _ _ _ (mdist_step tgt a v hv) (mdist_step tgt (a + v) v hv) (by
      unfold w at hW; linarith)
  obtain ⟨h1, h2⟩ := q_jump hv (hS a ha) hd
  refine ⟨fun p hp => ?_, ?_⟩
  · rcases mem_insert.1 hp with rfl | hp
    · exact h2
    · exact hS p (mem_of_mem_erase (mem_of_mem_erase hp))
  · rw [sum_insert hb', ← add_sum_erase S q ha, ← add_sum_erase (S.erase a) q hc']
    omega

/-- Along a whole zero-slack play. -/
lemma play {S₀ S : Finset Pos} (h : Relation.ReflTransGen Jump S₀ S) (h0 : W tgt S₀ ≤ 1)
    (hS₀ : ∀ p ∈ S₀, InReg p) (h1 : 1 ≤ W tgt S) :
    (∀ p ∈ S, InReg p) ∧ ∑ p ∈ S, q p ≤ ∑ p ∈ S₀, q p := by
  induction h with
  | refl => exact ⟨hS₀, le_rfl⟩
  | @tail S' T hr hj ih =>
    have hle := W_jump tgt hj
    obtain ⟨i1, i2⟩ := ih (h1.trans hle)
    obtain ⟨j1, j2⟩ := step hj (((W_reach tgt hr).trans h0).trans h1) i1
    exact ⟨j1, j2.trans i2⟩

/-! ## The starting army -/

lemma mdist_low {p : Pos} (hp : p.2 ≤ 0) : (p ∈ core ↔ mdist tgt p ≤ 7) ∧
    (p ∈ ring ↔ mdist tgt p = 8) := by
  have hbox : mdist tgt p ≤ 8 → p.1 ∈ Icc (-4 : ℤ) 4 ∧ p.2 ∈ Icc (-4 : ℤ) 0 := by
    intro h; simp only [mdist] at h; rw [Finset.mem_Icc, Finset.mem_Icc]; omega
  refine ⟨⟨(by decide : ∀ p ∈ core, mdist tgt p ≤ 7) p, fun h => ?_⟩,
    ⟨(by decide : ∀ p ∈ ring, mdist tgt p = 8) p, fun h => ?_⟩⟩
  · obtain ⟨hx, hy⟩ := hbox (by omega)
    exact (by decide +kernel : ∀ x ∈ Icc (-4 : ℤ) 4, ∀ y ∈ Icc (-4 : ℤ) 0,
      mdist tgt (x, y) ≤ 7 → (x, y) ∈ core) p.1 hx p.2 hy h
  · obtain ⟨hx, hy⟩ := hbox (by omega)
    exact (by decide +kernel : ∀ x ∈ Icc (-4 : ℤ) 4, ∀ y ∈ Icc (-4 : ℤ) 0,
      mdist tgt (x, y) = 8 → (x, y) ∈ ring) p.1 hx p.2 hy h

lemma core_sum : ∑ p ∈ core, (w tgt p - ω ^ 8) = 1 - 19 * ω ^ 8 := by
  have e : ∑ p ∈ core, (w tgt p - ω ^ 8) =
      ω ^ 4 + 3 * ω ^ 5 + 5 * ω ^ 6 + 7 * ω ^ 7 - 16 * ω ^ 8 := by
    have hc : ∑ p ∈ core, w tgt p = ω ^ 4 + 3 * ω ^ 5 + 5 * ω ^ 6 + 7 * ω ^ 7 := by
      unfold core w
      simp [mdist, Finset.sum_insert, Prod.ext_iff]
      ring
    rw [sum_sub_distrib, hc, sum_const, show core.card = 16 by decide]
    simp
  rw [e, ωp4, ωp5, ωp6, ωp7, ωp8]; ring

/-- **Zero slack.** An army of at most 19 soldiers in the half-plane weighs at most 1. If it
weighs 1, it contains the core, lies in core ∪ ring, and has exactly 19 soldiers. -/
lemma start {S : Finset Pos} (hS : ∀ p ∈ S, p.2 ≤ 0) (hcard : S.card ≤ 19) :
    W tgt S ≤ 1 ∧ (1 ≤ W tgt S → core ⊆ S ∧ S ⊆ core ∪ ring ∧ S.card = 19) := by
  have h0 := ω_pos
  have hl := ω_lt_one
  have h8 : 0 < ω ^ 8 := pow_pos h0 8
  -- signs of `w p - ω^8`
  have hpos : ∀ p ∈ core, 0 < w tgt p - ω ^ 8 := by
    intro p hp
    have hp0 : p.2 ≤ 0 := (by decide : ∀ p ∈ core, p.2 ≤ 0) p hp
    have := ((mdist_low hp0).1.1 hp)
    have := pow_lt_pow_right_of_lt_one₀ h0 hl (show mdist tgt p < 8 by omega)
    unfold w; linarith
  have hneg : ∀ p ∈ S, p ∉ core → w tgt p - ω ^ 8 ≤ 0 := by
    intro p hp hpc
    have h7 : 8 ≤ mdist tgt p := by
      by_contra h; exact hpc ((mdist_low (hS p hp)).1.2 (by omega))
    have := pow_le_pow_of_le_one h0.le hl.le h7
    unfold w; linarith
  -- `W S - |S| ω^8 = Σ_{S ∩ core} + Σ_{S \ core}`
  have hsplit : W tgt S = S.card * ω ^ 8 + ∑ p ∈ S ∩ core, (w tgt p - ω ^ 8) +
      ∑ p ∈ S \ core, (w tgt p - ω ^ 8) := by
    rw [add_assoc, sum_inter_add_sum_sdiff, sum_sub_distrib, sum_const, W]
    simp
  have hA : ∑ p ∈ S ∩ core, (w tgt p - ω ^ 8) + ∑ p ∈ core \ S, (w tgt p - ω ^ 8) =
      1 - 19 * ω ^ 8 := by
    rw [inter_comm, sum_inter_add_sum_sdiff, core_sum]
  have hA' : 0 ≤ ∑ p ∈ core \ S, (w tgt p - ω ^ 8) :=
    sum_nonneg fun p hp => (hpos p (mem_sdiff.1 hp).1).le
  have hB' : ∑ p ∈ S \ core, (w tgt p - ω ^ 8) ≤ 0 :=
    sum_nonpos fun p hp => hneg p (mem_sdiff.1 hp).1 (mem_sdiff.1 hp).2
  have hc : (S.card : ℝ) ≤ 19 := by exact_mod_cast hcard
  have hc' : (S.card : ℝ) * ω ^ 8 ≤ 19 * ω ^ 8 := mul_le_mul_of_nonneg_right hc h8.le
  refine ⟨by linarith, fun h1 => ?_⟩
  have eA : ∑ p ∈ core \ S, (w tgt p - ω ^ 8) = 0 := by linarith
  have eB : ∑ p ∈ S \ core, (w tgt p - ω ^ 8) = 0 := by linarith
  have eC : (S.card : ℝ) * ω ^ 8 = 19 * ω ^ 8 := by linarith
  refine ⟨fun p hp => ?_, fun p hp => ?_, ?_⟩
  · by_contra hpS
    have := (sum_eq_zero_iff_of_nonneg
      (fun p hp => (hpos p (mem_sdiff.1 hp).1).le)).1 eA p (mem_sdiff.2 ⟨hp, hpS⟩)
    linarith [hpos p hp]
  · by_cases hpc : p ∈ core
    · exact mem_union_left _ hpc
    · have := (sum_eq_zero_iff_of_nonpos
        (fun p hp => hneg p (mem_sdiff.1 hp).1 (mem_sdiff.1 hp).2)).1 eB p (mem_sdiff.2 ⟨hp, hpc⟩)
      refine mem_union_right _ ((mdist_low (hS p hp)).2.2 ?_)
      have e : ω ^ mdist tgt p = ω ^ 8 := by unfold w at this; linarith
      exact (pow_right_injective₀ h0 hl.ne) e
  · have := mul_right_cancel₀ h8.ne' eC
    exact_mod_cast this

/-- If at most one soldier stands on the right quarter of the ring, `q` totals at most 41. -/
lemma q_start {S : Finset Pos} (h : S ⊆ core ∪ ring) (hR : (S ∩ ringR).card ≤ 1) :
    ∑ p ∈ S, q p ≤ 41 := by
  have hpt : ∀ p ∈ core ∪ ring, q p ≤ (if p ∈ core then q p else 0) +
      (if p ∈ ringR then 3 else 0) := by decide +kernel
  calc ∑ p ∈ S, q p
      ≤ ∑ p ∈ S, ((if p ∈ core then q p else 0) + (if p ∈ ringR then 3 else 0)) :=
        sum_le_sum fun p hp => hpt p (h hp)
    _ = ∑ p ∈ S ∩ core, q p + (S ∩ ringR).card * 3 := by
        rw [sum_add_distrib, ← sum_filter, ← sum_filter, filter_mem_eq_inter, filter_mem_eq_inter,
          sum_const, smul_eq_mul]
    _ ≤ ∑ p ∈ core, q p + 1 * 3 :=
        Nat.add_le_add (sum_le_sum_of_subset inter_subset_right) (Nat.mul_le_mul_right 3 hR)
    _ = 41 := by decide +kernel

/-! ## The theorem for the target `(0, 4)` -/

/-- The case with at most one soldier on the right quarter of the ring. -/
lemma no_tgt_right {S₀ S : Finset Pos} (hS₀ : ∀ p ∈ S₀, p.2 ≤ 0) (hcard : S₀.card ≤ 19)
    (hR : (S₀ ∩ ringR).card ≤ 1) (h : Relation.ReflTransGen Jump S₀ S) : tgt ∉ S := by
  intro ht
  have h1 : 1 ≤ W tgt S := by
    have h2 : w tgt tgt ≤ W tgt S := single_le_sum (fun p _ => w_nonneg tgt p) ht
    have h3 : w tgt tgt = 1 := by simp [w, mdist]
    linarith
  obtain ⟨hle, hstr⟩ := start hS₀ hcard
  obtain ⟨-, hsub, -⟩ := hstr (h1.trans (W_reach tgt h))
  have hreg : ∀ p ∈ S₀, InReg p := fun p hp =>
    (by decide : ∀ p ∈ core ∪ ring, InReg p) p (hsub hp)
  have hq := (play h hle hreg h1).2
  have hq' : q tgt ≤ ∑ p ∈ S, q p := single_le_sum (f := q) (fun p _ => Nat.zero_le _) ht
  have h42 : q tgt = 42 := by decide
  have := q_start hsub hR
  omega

lemma no_tgt {S₀ S : Finset Pos} (hS₀ : ∀ p ∈ S₀, p.2 ≤ 0) (hcard : S₀.card ≤ 19)
    (h : Relation.ReflTransGen Jump S₀ S) : tgt ∉ S := by
  intro ht
  -- the army consists of the core and three ring cells
  have h1 : 1 ≤ W tgt S₀ := by
    have h2 : w tgt tgt ≤ W tgt S := single_le_sum (fun p _ => w_nonneg tgt p) ht
    have h3 : w tgt tgt = 1 := by simp [w, mdist]
    linarith [W_reach tgt h]
  obtain ⟨hcore, hsub, h19⟩ := (start hS₀ hcard).2 h1
  by_cases hR : (S₀ ∩ ringR).card ≤ 1
  · exact no_tgt_right hS₀ hcard hR h ht
  · -- otherwise reflect
    have hL : (S₀ ∩ ringL).card ≤ 1 := by
      have hd : ((S₀ ∩ ringL) ∪ (S₀ ∩ ringR)) ∪ core ⊆ S₀ :=
        union_subset (union_subset inter_subset_left inter_subset_left) hcore
      have hLR : Disjoint (S₀ ∩ ringL) (S₀ ∩ ringR) :=
        (by decide : Disjoint ringL ringR).mono inter_subset_right inter_subset_right
      have hC : Disjoint ((S₀ ∩ ringL) ∪ (S₀ ∩ ringR)) core :=
        (by decide : Disjoint (ringL ∪ ringR) core).mono_left
          (union_subset_union inter_subset_right inter_subset_right)
      have := card_le_card hd
      rw [card_union_of_disjoint hC, card_union_of_disjoint hLR, show core.card = 16 by decide]
        at this
      omega
    have hrefl := reach_map mirror (fun v => (-v.1, v.2)) (by decide)
      (fun a v => by
        ext
        · simp only [mirror_apply, Prod.fst_add]; ring
        · simp only [mirror_apply, Prod.snd_add]) h
    refine no_tgt_right (S₀ := S₀.map mirror) ?_ (by rwa [card_map]) ?_ hrefl
      (mem_map.2 ⟨tgt, ht, by decide⟩)
    · intro p hp
      obtain ⟨r, hr, rfl⟩ := mem_map.1 hp
      exact hS₀ r hr
    · have e : S₀.map mirror ∩ ringR = (S₀ ∩ ringL).map mirror := by
        rw [map_inter, show ringL.map mirror = ringR by decide]
      rw [e, card_map]; exact hL

end Level4

open Level4

/-- **20 soldiers are needed.** On the unbounded board, an army of at most 19 soldiers in the
half-plane `y ≤ 0` never reaches row 4. -/
theorem twenty_needed (S₀ : Finset Pos) (hS₀ : ∀ p ∈ S₀, p.2 ≤ 0) (hcard : S₀.card ≤ 19)
    (S : Finset Pos) (hS : Relation.ReflTransGen Jump S₀ S) : ∀ p ∈ S, p.2 < 4 := by
  intro p hp
  by_contra h4
  have h5 := conway_soldiers S₀ hS₀ S hS p hp
  have hp4 : p.2 = 4 := by omega
  have hsh := reach_map (shift p.1) id (fun v hv => hv)
    (fun a v => by
      ext
      · simp only [shift_apply, Prod.fst_add, id]; ring
      · simp only [shift_apply, Prod.snd_add, id]) hS
  refine no_tgt (S₀ := S₀.map (shift p.1)) ?_ (by rwa [card_map]) hsh ?_
  · intro r hr
    obtain ⟨s, hs, rfl⟩ := mem_map.1 hr
    exact hS₀ s hs
  · refine mem_map.2 ⟨p, hp, ?_⟩
    rw [shift_apply, hp4, sub_self]

/-- **The minimum on the unbounded board is exactly 20.** -/
theorem min_army_unbounded :
    (∃ S₀ S : Finset Pos, S₀.card = 20 ∧ (∀ p ∈ S₀, p.2 ≤ 0) ∧
      Relation.ReflTransGen Jump S₀ S ∧ ∃ p ∈ S, (4 : ℤ) ≤ p.2) ∧
    ∀ S₀ S : Finset Pos, (∀ p ∈ S₀, p.2 ≤ 0) → S₀.card < 20 →
      Relation.ReflTransGen Jump S₀ S → ∀ p ∈ S, p.2 < 4 := by
  refine ⟨?_, fun S₀ S h0 hc hS => twenty_needed S₀ h0 (by omega) S hS⟩
  obtain ⟨S₀, S, hc, h0, hS, p, hp, h4⟩ := minArmy_7.1
  exact ⟨S₀, S, hc, fun p hp => (h0 p hp).2, rtg_mono hS (fun _ _ h => h.1), p, hp,
    by exact_mod_cast h4⟩

/-- **Every wide board.** On every board of width `w ≥ 7`, the smallest army that reaches row 4,
the highest reachable row, has exactly 20 soldiers. -/
theorem minArmy_wide (w : ℕ) (hw : 7 ≤ w) : MinArmy w 4 20 := by
  have hmono : ∀ p : Pos, InStrip 7 p → InStrip w p := fun p hp =>
    ⟨hp.1, hp.2.trans_le (by exact_mod_cast hw)⟩
  refine ⟨?_, fun S₀ S h0 hc hS p hp => ?_⟩
  · obtain ⟨S₀, S, hc, h0, hS, p, hp, h4⟩ := minArmy_7.1
    exact ⟨S₀, S, hc, fun p hp => ⟨hmono p (h0 p hp).1, (h0 p hp).2⟩,
      rtg_mono hS (fun _ _ h => ⟨h.1, fun p hp => hmono p (h.2 p hp)⟩), p, hp, h4⟩
  · have := twenty_needed S₀ (fun p hp => (h0 p hp).2) (by omega) S
      (rtg_mono hS (fun _ _ h => h.1)) p hp
    exact_mod_cast this

/-- The smallest army that reaches the highest reachable row, as a function of the width. -/
def minArmySize : ℕ → ℕ
  | 0 => 0
  | 1 => 2
  | 2 => 2
  | 3 => 10
  | 4 => 10
  | 5 => 21
  | 6 => 21
  | _ => 20

/-- **The complete table.** For every width `w ≥ 1`, the smallest army that reaches the highest
reachable row `maxRow w` has exactly `minArmySize w` soldiers. -/
theorem min_army_all (w : ℕ) (hw : 1 ≤ w) : MinArmy w (maxRow w) (minArmySize w) := by
  rcases Nat.lt_or_ge w 7 with h | h
  · interval_cases w
    · exact minArmy_1
    · exact minArmy_2
    · exact minArmy_3
    · exact minArmy_4
    · exact minArmy_5
    · exact minArmy_6
  · obtain ⟨k, rfl⟩ := Nat.exists_eq_add_of_le h
    rw [show 7 + k = k + 7 by ring]
    exact minArmy_wide (k + 7) (by omega)

end ConwaySoldiers

#print axioms ConwaySoldiers.twenty_needed
#print axioms ConwaySoldiers.min_army_unbounded
#print axioms ConwaySoldiers.min_army_all
