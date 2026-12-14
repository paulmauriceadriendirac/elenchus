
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
