import EGAModularity

/-!
# EGA with two factors of unequal size: an exact population boundary

`EGAModularity` and `EGAMultiFactor` treat factors with the same number of items. Here the two
factors may differ in size (`n₁` and `n₂` items) and in item quality (all items of factor `k`
are parallel, with loading `lₖ` and unique variance `θₖ`).

Part A (any two-block graph). Two blocks of `n₁` and `n₂` nodes, within weights `a₁`, `a₂`,
between weight `b`, no self-loops:

* `uneq_identity`: `k₁ k₂ - b · 2m = (n₁ - 1)(n₂ - 1) a₁ a₂ - n₁ n₂ b²`, where `kₖ` are the
  degrees and `2m` the total weight.
* `uneq_recover`: if `n₁ n₂ b² < (n₁ - 1)(n₂ - 1) a₁ a₂`, the planted partition is the unique
  maximizer of modularity. This is the geometric-mean version of `n b < (n - 1) a`.
* `uneq_fail`: if the inequality is reversed, a single community scores strictly higher.

Part B (two parallel factors). With factor correlation `|φ| < 1` and signal sums
`Sₖ = nₖ lₖ² / θₖ`, the population partial-correlation network has exactly this form, and

* `egaU_recover`: if `n₁ n₂ φ² < (n₁ - 1)(n₂ - 1)(1 + S₁(1 - φ²))(1 + S₂(1 - φ²))`, modularity
  recovers the two factors uniquely;
* `egaU_fail`: if the inequality is reversed, one community scores strictly higher.

Consequences (`more_items_help`, `balanced_best`): adding items to either factor never hurts
recovery, and for a fixed total number of equally good items the balanced split is best.
-/

open Finset

set_option linter.unusedSectionVars false
set_option linter.deprecated false
set_option linter.unusedSimpArgs false
set_option linter.unusedVariables false
set_option linter.unusedTactic false
set_option linter.unnecessarySeqFocus false

namespace EGAU

open EGA

variable {n₁ n₂ : ℕ}

/-- Which factor an item belongs to. -/
def side : Fin n₁ ⊕ Fin n₂ → Fin 2
  | .inl _ => 0
  | .inr _ => 1

/-- Block weights: `a₁` within block 0, `a₂` within block 1, `b` between. -/
def cw (a₁ a₂ b : ℝ) : Fin 2 → Fin 2 → ℝ := ![![a₁, b], ![b, a₂]]

/-- Two blocks of unequal size, no self-loops. -/
noncomputable def W2 (a₁ a₂ b : ℝ) (i j : Fin n₁ ⊕ Fin n₂) : ℝ :=
  if i = j then 0 else cw a₁ a₂ b (side i) (side j)

lemma sum_off_diag {m : ℕ} (x : Fin m) (c : ℝ) :
    ∑ j : Fin m, (if x = j then (0 : ℝ) else c) = (m - 1) * c := by
  have : ∀ j : Fin m, (if x = j then (0 : ℝ) else c) = c - (if x = j then c else 0) := by
    intro j; split_ifs <;> ring
  rw [sum_congr rfl fun j _ => this j, sum_sub_distrib, sum_ite_eq]
  simp; ring

lemma deg_inl (a₁ a₂ b : ℝ) (x : Fin n₁) :
    deg (W2 (n₁ := n₁) (n₂ := n₂) a₁ a₂ b) (.inl x) = (n₁ - 1) * a₁ + n₂ * b := by
  unfold deg W2
  rw [Fintype.sum_sum_type]
  simp only [Sum.inl.injEq, reduceCtorEq, ite_false, side, cw]
  rw [sum_off_diag]
  simp

lemma deg_inr (a₁ a₂ b : ℝ) (y : Fin n₂) :
    deg (W2 (n₁ := n₁) (n₂ := n₂) a₁ a₂ b) (.inr y) = n₁ * b + (n₂ - 1) * a₂ := by
  unfold deg W2
  rw [Fintype.sum_sum_type]
  simp only [Sum.inr.injEq, reduceCtorEq, ite_false, side, cw]
  rw [sum_off_diag]
  simp

/-- Degrees of the two blocks. -/
noncomputable def k₁ (n₁ n₂ : ℕ) (a₁ b : ℝ) : ℝ := (n₁ - 1) * a₁ + n₂ * b
noncomputable def k₂ (n₁ n₂ : ℕ) (a₂ b : ℝ) : ℝ := n₁ * b + (n₂ - 1) * a₂

lemma total_W2 (a₁ a₂ b : ℝ) :
    total (W2 (n₁ := n₁) (n₂ := n₂) a₁ a₂ b) = n₁ * k₁ n₁ n₂ a₁ b + n₂ * k₂ n₁ n₂ a₂ b := by
  unfold total
  rw [Fintype.sum_sum_type]
  simp only [deg_inl, deg_inr, sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul, k₁, k₂]

/-- **The key identity.** `k₁ k₂ - b · 2m = (n₁ - 1)(n₂ - 1) a₁ a₂ - n₁ n₂ b²`. -/
theorem uneq_identity (a₁ a₂ b : ℝ) :
    k₁ n₁ n₂ a₁ b * k₂ n₁ n₂ a₂ b - b * (n₁ * k₁ n₁ n₂ a₁ b + n₂ * k₂ n₁ n₂ a₂ b)
      = (n₁ - 1) * (n₂ - 1) * a₁ * a₂ - n₁ * n₂ * b ^ 2 := by
  unfold k₁ k₂; ring

/-- Within-block identities: `aₖ · 2m - kₖ²`. -/
lemma within₁_identity (a₁ a₂ b : ℝ) :
    a₁ * (n₁ * k₁ n₁ n₂ a₁ b + n₂ * k₂ n₁ n₂ a₂ b) - k₁ n₁ n₂ a₁ b ^ 2
      = (n₁ - 1) * a₁ ^ 2 + 2 * n₂ * a₁ * b + n₂ * (n₂ - 1) * a₁ * a₂ - n₂ ^ 2 * b ^ 2 := by
  unfold k₁ k₂; ring

lemma within₂_identity (a₁ a₂ b : ℝ) :
    a₂ * (n₁ * k₁ n₁ n₂ a₁ b + n₂ * k₂ n₁ n₂ a₂ b) - k₂ n₁ n₂ a₂ b ^ 2
      = (n₂ - 1) * a₂ ^ 2 + 2 * n₁ * a₂ * b + n₁ * (n₁ - 1) * a₁ * a₂ - n₁ ^ 2 * b ^ 2 := by
  unfold k₁ k₂; ring

lemma B_W2 (a₁ a₂ b : ℝ) (i j : Fin n₁ ⊕ Fin n₂) :
    B (W2 a₁ a₂ b) i j = W2 a₁ a₂ b i j -
      deg (W2 (n₁ := n₁) (n₂ := n₂) a₁ a₂ b) i * deg (W2 (n₁ := n₁) (n₂ := n₂) a₁ a₂ b) j /
        (n₁ * k₁ n₁ n₂ a₁ b + n₂ * k₂ n₁ n₂ a₂ b) := by
  unfold B; rw [total_W2]

/-- **Two unequal blocks, recovery.** If `n₁ n₂ b² < (n₁ - 1)(n₂ - 1) a₁ a₂`, the planted
partition is the unique modularity maximizer. -/
theorem uneq_recover (a₁ a₂ b : ℝ) (hn₁ : 2 ≤ n₁) (hn₂ : 2 ≤ n₂) (ha₁ : 0 < a₁) (ha₂ : 0 < a₂)
    (hb : 0 ≤ b) (h : n₁ * n₂ * b ^ 2 < (n₁ - 1) * (n₂ - 1) * a₁ * a₂)
    {γ : Type*} [DecidableEq γ] (c : Fin n₁ ⊕ Fin n₂ → γ) :
    modQ (W2 a₁ a₂ b) c ≤ modQ (W2 a₁ a₂ b) (side : Fin n₁ ⊕ Fin n₂ → Fin 2) ∧
      ((∃ i j, (c i = c j) ≠ (side i = side j)) →
        modQ (W2 a₁ a₂ b) c < modQ (W2 a₁ a₂ b) (side : Fin n₁ ⊕ Fin n₂ → Fin 2)) := by
  have h1 : (2 : ℝ) ≤ n₁ := by exact_mod_cast hn₁
  have h2 : (2 : ℝ) ≤ n₂ := by exact_mod_cast hn₂
  set T := (n₁ : ℝ) * k₁ n₁ n₂ a₁ b + n₂ * k₂ n₁ n₂ a₂ b with hT
  have hk₁ : 0 < k₁ n₁ n₂ a₁ b := by unfold k₁; nlinarith
  have hk₂ : 0 < k₂ n₁ n₂ a₂ b := by unfold k₂; nlinarith
  have hTpos : 0 < T := by positivity
  -- between: b T < k₁ k₂
  have hbet : b * T < k₁ n₁ n₂ a₁ b * k₂ n₁ n₂ a₂ b := by
    have := uneq_identity (n₁ := n₁) (n₂ := n₂) a₁ a₂ b; rw [← hT] at this; linarith
  -- within: k² < a T
  have hw₁ : k₁ n₁ n₂ a₁ b ^ 2 < a₁ * T := by
    have hid := within₁_identity (n₁ := n₁) (n₂ := n₂) a₁ a₂ b
    rw [← hT] at hid
    have key : n₂ ^ 2 * b ^ 2 < n₂ * (n₂ - 1) * a₁ * a₂ := by
      have hn1 : (0 : ℝ) < n₁ := by linarith
      have : (n₁ : ℝ) * (n₂ ^ 2 * b ^ 2) < n₁ * (n₂ * (n₂ - 1) * a₁ * a₂) := by
        have hp : 0 ≤ (n₂ : ℝ) * (n₂ - 1) * a₁ * a₂ := by
          have : 0 ≤ (n₂ : ℝ) - 1 := by linarith
          positivity
        nlinarith
      exact lt_of_mul_lt_mul_left this hn1.le
    have : 0 ≤ (n₁ - 1 : ℝ) * a₁ ^ 2 + 2 * n₂ * a₁ * b := by
      have : 0 ≤ (n₁ : ℝ) - 1 := by linarith
      positivity
    linarith
  have hw₂ : k₂ n₁ n₂ a₂ b ^ 2 < a₂ * T := by
    have hid := within₂_identity (n₁ := n₁) (n₂ := n₂) a₁ a₂ b
    rw [← hT] at hid
    have key : n₁ ^ 2 * b ^ 2 < n₁ * (n₁ - 1) * a₁ * a₂ := by
      have hn2 : (0 : ℝ) < n₂ := by linarith
      have : (n₂ : ℝ) * (n₁ ^ 2 * b ^ 2) < n₂ * (n₁ * (n₁ - 1) * a₁ * a₂) := by
        have hp : 0 ≤ (n₁ : ℝ) * (n₁ - 1) * a₁ * a₂ := by
          have : 0 ≤ (n₁ : ℝ) - 1 := by linarith
          positivity
        nlinarith
      exact lt_of_mul_lt_mul_left this hn2.le
    have : 0 ≤ (n₂ - 1 : ℝ) * a₂ ^ 2 + 2 * n₁ * a₂ * b := by
      have : 0 ≤ (n₂ : ℝ) - 1 := by linarith
      positivity
    linarith
  have hin : ∀ i j : Fin n₁ ⊕ Fin n₂, i ≠ j → side i = side j → 0 < B (W2 a₁ a₂ b) i j := by
    intro i j hij hs
    rw [B_W2, ← hT]
    rcases i with x | y <;> rcases j with x' | y'
    · simp only [W2, hij, ite_false, side, cw, deg_inl]
      simp only [Matrix.cons_val_zero, Matrix.cons_val', Matrix.empty_val',
        Matrix.cons_val_fin_one]
      rw [sub_pos, div_lt_iff₀ hTpos]
      have : (n₁ - 1 : ℝ) * a₁ + n₂ * b = k₁ n₁ n₂ a₁ b := rfl
      rw [this]; nlinarith
    · exact absurd hs (by simp [side])
    · exact absurd hs (by simp [side])
    · simp only [W2, hij, ite_false, side, cw, deg_inr]
      simp only [Matrix.cons_val_one, Matrix.head_cons, Matrix.cons_val', Matrix.empty_val',
        Matrix.cons_val_fin_one]
      rw [sub_pos, div_lt_iff₀ hTpos]
      have : (n₁ : ℝ) * b + (n₂ - 1) * a₂ = k₂ n₁ n₂ a₂ b := rfl
      rw [this]; nlinarith
  have hout : ∀ i j : Fin n₁ ⊕ Fin n₂, side i ≠ side j → B (W2 a₁ a₂ b) i j < 0 := by
    intro i j hs
    have hij : i ≠ j := fun h => hs (by rw [h])
    rw [B_W2, ← hT]
    rcases i with x | y <;> rcases j with x' | y'
    · exact absurd rfl hs
    · simp only [W2, hij, ite_false, side, cw, deg_inl, deg_inr]
      simp only [Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.head_cons, Matrix.cons_val',
        Matrix.empty_val', Matrix.cons_val_fin_one]
      rw [sub_neg, lt_div_iff₀ hTpos]
      have e1 : (n₁ - 1 : ℝ) * a₁ + n₂ * b = k₁ n₁ n₂ a₁ b := rfl
      have e2 : (n₁ : ℝ) * b + (n₂ - 1) * a₂ = k₂ n₁ n₂ a₂ b := rfl
      rw [e1, e2]; linarith
    · simp only [W2, hij, ite_false, side, cw, deg_inl, deg_inr]
      simp only [Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.head_cons, Matrix.cons_val',
        Matrix.empty_val', Matrix.cons_val_fin_one]
      rw [sub_neg, lt_div_iff₀ hTpos]
      have e1 : (n₁ - 1 : ℝ) * a₁ + n₂ * b = k₁ n₁ n₂ a₁ b := rfl
      have e2 : (n₁ : ℝ) * b + (n₂ - 1) * a₂ = k₂ n₁ n₂ a₂ b := rfl
      rw [e1, e2]; linarith
    · exact absurd rfl hs
  exact ⟨modQ_le _ side hin hout c, modQ_lt _ side hin hout c⟩

/-- **Two unequal blocks, failure.** If `(n₁ - 1)(n₂ - 1) a₁ a₂ < n₁ n₂ b²`, one community for
everything has strictly higher modularity than the planted partition. -/
theorem uneq_fail (a₁ a₂ b : ℝ) (hn₁ : 1 ≤ n₁) (hn₂ : 1 ≤ n₂) (ha₁ : 0 ≤ a₁) (ha₂ : 0 ≤ a₂)
    (hb : 0 ≤ b) (h : (n₁ - 1) * (n₂ - 1) * a₁ * a₂ < n₁ * n₂ * b ^ 2) :
    modQ (W2 a₁ a₂ b) (side : Fin n₁ ⊕ Fin n₂ → Fin 2) <
      modQ (W2 (n₁ := n₁) (n₂ := n₂) a₁ a₂ b) (fun _ => ()) := by
  have h1 : (1 : ℝ) ≤ n₁ := by exact_mod_cast hn₁
  have h2 : (1 : ℝ) ≤ n₂ := by exact_mod_cast hn₂
  set T := (n₁ : ℝ) * k₁ n₁ n₂ a₁ b + n₂ * k₂ n₁ n₂ a₂ b with hT
  have hbpos : 0 < b := by
    by_contra hb0
    have : b = 0 := by linarith
    subst this
    have : 0 ≤ (n₁ - 1 : ℝ) * (n₂ - 1) * a₁ * a₂ := by
      have : 0 ≤ (n₁ : ℝ) - 1 := by linarith
      have : 0 ≤ (n₂ : ℝ) - 1 := by linarith
      positivity
    nlinarith
  have hk₁ : 0 < k₁ n₁ n₂ a₁ b := by
    unfold k₁; have : 0 ≤ (n₁ : ℝ) - 1 := by linarith
    have : 0 < (n₂ : ℝ) * b := by positivity
    nlinarith
  have hk₂ : 0 < k₂ n₁ n₂ a₂ b := by
    unfold k₂; have : 0 ≤ (n₂ : ℝ) - 1 := by linarith
    have : 0 < (n₁ : ℝ) * b := by positivity
    nlinarith
  have hTpos : 0 < T := by positivity
  have hbet : k₁ n₁ n₂ a₁ b * k₂ n₁ n₂ a₂ b < b * T := by
    have := uneq_identity (n₁ := n₁) (n₂ := n₂) a₁ a₂ b; rw [← hT] at this; linarith
  have hcross : ∀ i j : Fin n₁ ⊕ Fin n₂, side i ≠ side j → 0 < B (W2 a₁ a₂ b) i j := by
    intro i j hs
    have hij : i ≠ j := fun h => hs (by rw [h])
    rw [B_W2, ← hT]
    rcases i with x | y <;> rcases j with x' | y'
    · exact absurd rfl hs
    · simp only [W2, hij, ite_false, side, cw, deg_inl, deg_inr]
      simp only [Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.head_cons, Matrix.cons_val',
        Matrix.empty_val', Matrix.cons_val_fin_one]
      rw [sub_pos, div_lt_iff₀ hTpos]
      have e1 : (n₁ - 1 : ℝ) * a₁ + n₂ * b = k₁ n₁ n₂ a₁ b := rfl
      have e2 : (n₁ : ℝ) * b + (n₂ - 1) * a₂ = k₂ n₁ n₂ a₂ b := rfl
      rw [e1, e2]; linarith
    · simp only [W2, hij, ite_false, side, cw, deg_inl, deg_inr]
      simp only [Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.head_cons, Matrix.cons_val',
        Matrix.empty_val', Matrix.cons_val_fin_one]
      rw [sub_pos, div_lt_iff₀ hTpos]
      have e1 : (n₁ - 1 : ℝ) * a₁ + n₂ * b = k₁ n₁ n₂ a₁ b := rfl
      have e2 : (n₁ : ℝ) * b + (n₂ - 1) * a₂ = k₂ n₁ n₂ a₂ b := rfl
      rw [e1, e2]; linarith
    · exact absurd rfl hs
  have term_le : ∀ i j : Fin n₁ ⊕ Fin n₂,
      (if side i = side j then B (W2 a₁ a₂ b) i j else 0) ≤
        (if (fun _ : Fin n₁ ⊕ Fin n₂ => ()) i = (fun _ : Fin n₁ ⊕ Fin n₂ => ()) j
          then B (W2 a₁ a₂ b) i j else 0) := by
    intro i j
    by_cases hs : side i = side j
    · simp [hs]
    · simp only [hs, ite_false, ite_true]; exact (hcross i j hs).le
  unfold modQ
  have x0 : Fin n₁ := ⟨0, by omega⟩
  have y0 : Fin n₂ := ⟨0, by omega⟩
  apply sum_lt_sum (fun i _ => sum_le_sum fun j _ => term_le i j)
  refine ⟨.inl x0, mem_univ _, sum_lt_sum (fun j _ => term_le _ j) ⟨.inr y0, mem_univ _, ?_⟩⟩
  have hs : side (Sum.inl x0 : Fin n₁ ⊕ Fin n₂) ≠ side (Sum.inr y0 : Fin n₁ ⊕ Fin n₂) := by
    simp [side]
  simp only [hs, ite_false, ite_true]
  exact hcross _ _ hs


/-! ## Part B: two parallel factors of unequal size -/

section Factor

open FactorNetworks

variable (n₁ n₂ : ℕ) {l₁ l₂ θ₁ θ₂ φ : ℝ} (hl₁ : 0 < l₁) (hl₂ : 0 < l₂) (hθ₁ : 0 < θ₁)
  (hθ₂ : 0 < θ₂) (hφ : |φ| < 1)

/-- Two correlated factors: `n₁` parallel items with loading `l₁` and unique variance `θ₁`,
and `n₂` parallel items with `l₂`, `θ₂`; factor correlation `φ`. -/
noncomputable def mod2 : SSModel (Fin n₁ ⊕ Fin n₂) (Fin 2) where
  blk := side
  lam := Sum.elim (fun _ => l₁) (fun _ => l₂)
  theta := Sum.elim (fun _ => θ₁) (fun _ => θ₂)
  Phi := Phi2 φ
  lam_pos := by intro i; rcases i with x | y <;> simp [hl₁, hl₂]
  theta_pos := by intro i; rcases i with x | y <;> simp [hθ₁, hθ₂]
  Phi_pd := Phi2_pd hφ

/-- Signal sums `Sₖ = nₖ lₖ² / θₖ`. -/
noncomputable def S₁ (n₁ : ℕ) (l₁ θ₁ : ℝ) : ℝ := n₁ * (l₁ ^ 2 / θ₁)
noncomputable def S₂ (n₂ : ℕ) (l₂ θ₂ : ℝ) : ℝ := n₂ * (l₂ ^ 2 / θ₂)

lemma mod2_Sb0 : (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).Sb 0 = S₁ n₁ l₁ θ₁ := by
  unfold SSModel.Sb SSModel.t S₁
  rw [sum_filter, Fintype.sum_sum_type]
  simp [mod2, side]

lemma mod2_Sb1 : (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).Sb 1 = S₂ n₂ l₂ θ₂ := by
  unfold SSModel.Sb SSModel.t S₂
  rw [sum_filter, Fintype.sum_sum_type]
  simp [mod2, side]

/-- Diagonal entries of `Φ⁻¹ + D`. -/
noncomputable def α₁ (n₁ : ℕ) (l₁ θ₁ φ : ℝ) : ℝ := 1 / (1 - φ ^ 2) + S₁ n₁ l₁ θ₁
noncomputable def α₂ (n₂ : ℕ) (l₂ θ₂ φ : ℝ) : ℝ := 1 / (1 - φ ^ 2) + S₂ n₂ l₂ θ₂
noncomputable def det2 (n₁ n₂ : ℕ) (l₁ θ₁ l₂ θ₂ φ : ℝ) : ℝ :=
  α₁ n₁ l₁ θ₁ φ * α₂ n₂ l₂ θ₂ φ - βp φ ^ 2

include hl₁ hl₂ hθ₁ hθ₂ hφ in
lemma alpha_ge : 1 / (1 - φ ^ 2) ≤ α₁ n₁ l₁ θ₁ φ ∧ 1 / (1 - φ ^ 2) ≤ α₂ n₂ l₂ θ₂ φ := by
  unfold α₁ α₂ S₁ S₂
  constructor <;> (have : 0 ≤ (n₁ : ℝ) * (l₁ ^ 2 / θ₁) := by positivity) <;>
    (have : 0 ≤ (n₂ : ℝ) * (l₂ ^ 2 / θ₂) := by positivity) <;> linarith

include hl₁ hl₂ hθ₁ hθ₂ hφ in
lemma det2_pos : 0 < det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ := by
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have h1 : 0 < 1 - φ ^ 2 := by linarith
  obtain ⟨ha, hb⟩ := alpha_ge n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ
  have hu : 0 < 1 / (1 - φ ^ 2) := by positivity
  have hprod : (1 / (1 - φ ^ 2)) ^ 2 ≤ α₁ n₁ l₁ θ₁ φ * α₂ n₂ l₂ θ₂ φ := by
    rw [sq]; exact mul_le_mul ha hb hu.le (le_trans hu.le ha)
  have hβ : βp φ ^ 2 < (1 / (1 - φ ^ 2)) ^ 2 := by
    unfold βp
    rw [div_pow, div_pow, one_pow]
    exact div_lt_div_of_pos_right hφ2 (by positivity)
  unfold det2; linarith

lemma mod2_N : (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).N =
    !![α₂ n₂ l₂ θ₂ φ / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ, βp φ / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ;
       βp φ / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ, α₁ n₁ l₁ θ₁ φ / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ] := by
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have h1 : (1 : ℝ) - φ ^ 2 ≠ 0 := by linarith
  have hdet := (det2_pos n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).ne'
  have hPinv : (Phi2 φ)⁻¹ = !![1 / (1 - φ ^ 2), -φ / (1 - φ ^ 2); -φ / (1 - φ ^ 2), 1 / (1 - φ ^ 2)] := by
    apply Matrix.inv_eq_right_inv
    rw [Phi2, Matrix.mul_fin_two, Matrix.one_fin_two]
    ext i j; fin_cases i <;> fin_cases j <;> simp <;> field_simp <;> ring
  have hD : (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).D = !![S₁ n₁ l₁ θ₁, 0; 0, S₂ n₂ l₂ θ₂] := by
    ext i j; fin_cases i <;> fin_cases j <;> simp [SSModel.D, mod2_Sb0, mod2_Sb1]
  have hsum : (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).Phi⁻¹ + (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).D
      = !![α₁ n₁ l₁ θ₁ φ, -βp φ; -βp φ, α₂ n₂ l₂ θ₂ φ] := by
    rw [show (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).Phi = Phi2 φ from rfl, hPinv, hD]
    ext i j; fin_cases i <;> fin_cases j <;> simp [α₁, α₂, βp] <;> ring
  unfold SSModel.N
  rw [hsum]
  apply Matrix.inv_eq_right_inv
  rw [Matrix.mul_fin_two, Matrix.one_fin_two]
  ext i j; fin_cases i <;> fin_cases j <;> simp <;> field_simp <;> (try unfold det2) <;> ring

/-- Items of the same factor share the same node factor `w`. -/
lemma mod2_w_inl (x x' : Fin n₁) :
    (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inl x) = (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inl x') := by
  unfold SSModel.w SSModel.K SSModel.a
  simp [mod2, side]

lemma mod2_w_inr (y y' : Fin n₂) :
    (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inr y) = (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inr y') := by
  unfold SSModel.w SSModel.K SSModel.a
  simp [mod2, side]

/-- The population partial-correlation network: edge weights `|ρᵢⱼ|`, no self-loops. -/
noncomputable def Wnet2 : Fin n₁ ⊕ Fin n₂ → Fin n₁ ⊕ Fin n₂ → ℝ :=
  fun i j => if i = j then 0 else |(mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).pcor i j|

/-- The network has the two-block form of Part A. -/
lemma Wnet2_eq (x0 : Fin n₁) (y0 : Fin n₂) :
    Wnet2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ = W2
      (α₂ n₂ l₂ θ₂ φ / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ * (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inl x0) ^ 2)
      (α₁ n₁ l₁ θ₁ φ / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ * (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inr y0) ^ 2)
      (|βp φ| / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ * (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inl x0) *
        (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inr y0)) := by
  have hdet := det2_pos n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ
  obtain ⟨ha, hb⟩ := alpha_ge n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have hu : 0 < 1 / (1 - φ ^ 2) := by have : 0 < 1 - φ ^ 2 := by linarith
                                      positivity
  have hα₁ : 0 < α₁ n₁ l₁ θ₁ φ := by linarith
  have hα₂ : 0 < α₂ n₂ l₂ θ₂ φ := by linarith
  have hw₁ := (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w_pos (.inl x0)
  have hw₂ := (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w_pos (.inr y0)
  funext i j
  unfold Wnet2 W2
  by_cases hij : i = j
  · simp [hij]
  rw [if_neg hij, if_neg hij, (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).pcor_eq hij, mod2_N,
    show (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).blk = side from rfl]
  rcases i with x | y <;> rcases j with x' | y'
  · rw [mod2_w_inl n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ x x0, mod2_w_inl n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ x' x0]
    simp only [side, cw, Matrix.of_apply, Matrix.cons_val', Matrix.cons_val_zero,
      Matrix.empty_val', Matrix.cons_val_fin_one]
    rw [abs_of_nonneg (by positivity)]; ring
  · rw [mod2_w_inl n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ x x0, mod2_w_inr n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ y' y0]
    simp only [side, cw, Matrix.of_apply, Matrix.cons_val', Matrix.cons_val_zero,
      Matrix.cons_val_one, Matrix.head_cons, Matrix.empty_val', Matrix.cons_val_fin_one]
    rw [abs_mul, abs_mul, abs_div, abs_of_pos hdet, abs_of_pos hw₁, abs_of_pos hw₂]
  · rw [mod2_w_inr n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ y y0, mod2_w_inl n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ x' x0]
    simp only [side, cw, Matrix.of_apply, Matrix.cons_val', Matrix.cons_val_zero,
      Matrix.cons_val_one, Matrix.head_cons, Matrix.empty_val', Matrix.cons_val_fin_one]
    rw [abs_mul, abs_mul, abs_div, abs_of_pos hdet, abs_of_pos hw₁, abs_of_pos hw₂]; ring
  · rw [mod2_w_inr n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ y y0, mod2_w_inr n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ y' y0]
    simp only [side, cw, Matrix.of_apply, Matrix.cons_val', Matrix.cons_val_one,
      Matrix.head_cons, Matrix.empty_val', Matrix.cons_val_fin_one]
    rw [abs_of_nonneg (by positivity)]; ring

/-- The recovery margin `(n₁ - 1)(n₂ - 1)(1 + S₁(1 - φ²))(1 + S₂(1 - φ²)) - n₁ n₂ φ²`. -/
noncomputable def margin (n₁ n₂ : ℕ) (l₁ θ₁ l₂ θ₂ φ : ℝ) : ℝ :=
  (n₁ - 1) * (n₂ - 1) * (1 + S₁ n₁ l₁ θ₁ * (1 - φ ^ 2)) * (1 + S₂ n₂ l₂ θ₂ * (1 - φ ^ 2))
    - n₁ * n₂ * φ ^ 2

/-- The graph-level margin of Part A equals the model margin times a positive factor. -/
lemma graph_margin (w₁ w₂ : ℝ) (hφ2 : φ ^ 2 < 1) :
    (n₁ - 1) * (n₂ - 1) * (α₂ n₂ l₂ θ₂ φ / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ * w₁ ^ 2) *
        (α₁ n₁ l₁ θ₁ φ / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ * w₂ ^ 2)
      - n₁ * n₂ * (|βp φ| / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ * w₁ * w₂) ^ 2
      = margin n₁ n₂ l₁ θ₁ l₂ θ₂ φ *
          (w₁ ^ 2 * w₂ ^ 2 / (det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ ^ 2 * (1 - φ ^ 2) ^ 2)) := by
  have h1 : (1 : ℝ) - φ ^ 2 ≠ 0 := by linarith
  have hb : |βp φ| ^ 2 = βp φ ^ 2 := sq_abs _
  by_cases hd : det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ = 0
  · simp [hd]
  have e : (|βp φ| / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ * w₁ * w₂) ^ 2
      = βp φ ^ 2 / det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ ^ 2 * w₁ ^ 2 * w₂ ^ 2 := by
    rw [mul_pow, mul_pow, div_pow, hb]
  rw [e]
  unfold margin α₁ α₂ βp
  field_simp

include hl₁ hl₂ hθ₁ hθ₂ hφ in
/-- **Theorem (EGA recovers two factors of unequal size).** If
`n₁ n₂ φ² < (n₁ - 1)(n₂ - 1)(1 + S₁(1 - φ²))(1 + S₂(1 - φ²))`, the factor partition is the
unique maximizer of modularity in the population partial-correlation network. -/
theorem egaU_recover (hn₁ : 2 ≤ n₁) (hn₂ : 2 ≤ n₂)
    (h : n₁ * n₂ * φ ^ 2 <
      (n₁ - 1) * (n₂ - 1) * (1 + S₁ n₁ l₁ θ₁ * (1 - φ ^ 2)) * (1 + S₂ n₂ l₂ θ₂ * (1 - φ ^ 2)))
    {γ : Type*} [DecidableEq γ] (c : Fin n₁ ⊕ Fin n₂ → γ) :
    modQ (Wnet2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ) c ≤
        modQ (Wnet2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ) (side : Fin n₁ ⊕ Fin n₂ → Fin 2) ∧
      ((∃ i j, (c i = c j) ≠ (side i = side j)) →
        modQ (Wnet2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ) c <
          modQ (Wnet2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ) (side : Fin n₁ ⊕ Fin n₂ → Fin 2)) := by
  have x0 : Fin n₁ := ⟨0, by omega⟩
  have y0 : Fin n₂ := ⟨0, by omega⟩
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have hdet := det2_pos n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ
  obtain ⟨ha, hb⟩ := alpha_ge n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ
  have hu : 0 < 1 / (1 - φ ^ 2) := by have : 0 < 1 - φ ^ 2 := by linarith
                                      positivity
  have hw₁ := (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w_pos (.inl x0)
  have hw₂ := (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w_pos (.inr y0)
  rw [Wnet2_eq n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ x0 y0]
  have hα₁ : 0 < α₁ n₁ l₁ θ₁ φ := by linarith
  have hα₂ : 0 < α₂ n₂ l₂ θ₂ φ := by linarith
  refine uneq_recover _ _ _ hn₁ hn₂ (mul_pos (div_pos hα₂ hdet) (pow_pos hw₁ 2))
    (mul_pos (div_pos hα₁ hdet) (pow_pos hw₂ 2)) (by positivity) ?_ c
  have hm : 0 < margin n₁ n₂ l₁ θ₁ l₂ θ₂ φ := by unfold margin; linarith
  have hpos : 0 < (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inl x0) ^ 2 *
      (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inr y0) ^ 2 /
        (det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ ^ 2 * (1 - φ ^ 2) ^ 2) := by
    have : 0 < 1 - φ ^ 2 := by linarith
    positivity
  have := graph_margin n₁ n₂ (l₁ := l₁) (θ₁ := θ₁) (l₂ := l₂) (θ₂ := θ₂)
    ((mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inl x0)) ((mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inr y0)) hφ2
  have := mul_pos hm hpos
  linarith

include hl₁ hl₂ hθ₁ hθ₂ hφ in
/-- **Theorem (EGA fails).** If the inequality is reversed, putting every item in one community
scores strictly higher than the true factor partition, even with infinite data. -/
theorem egaU_fail (hn₁ : 1 ≤ n₁) (hn₂ : 1 ≤ n₂)
    (h : (n₁ - 1) * (n₂ - 1) * (1 + S₁ n₁ l₁ θ₁ * (1 - φ ^ 2)) * (1 + S₂ n₂ l₂ θ₂ * (1 - φ ^ 2))
      < n₁ * n₂ * φ ^ 2) :
    modQ (Wnet2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ) (side : Fin n₁ ⊕ Fin n₂ → Fin 2) <
      modQ (Wnet2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ) (fun _ => ()) := by
  have x0 : Fin n₁ := ⟨0, by omega⟩
  have y0 : Fin n₂ := ⟨0, by omega⟩
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have hdet := det2_pos n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ
  obtain ⟨ha, hb⟩ := alpha_ge n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ
  have hu : 0 < 1 / (1 - φ ^ 2) := by have : 0 < 1 - φ ^ 2 := by linarith
                                      positivity
  have hw₁ := (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w_pos (.inl x0)
  have hw₂ := (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w_pos (.inr y0)
  rw [Wnet2_eq n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ x0 y0]
  have hα₁ : 0 < α₁ n₁ l₁ θ₁ φ := by linarith
  have hα₂ : 0 < α₂ n₂ l₂ θ₂ φ := by linarith
  refine uneq_fail _ _ _ hn₁ hn₂ (mul_pos (div_pos hα₂ hdet) (pow_pos hw₁ 2)).le
    (mul_pos (div_pos hα₁ hdet) (pow_pos hw₂ 2)).le (by positivity) ?_
  have hm : margin n₁ n₂ l₁ θ₁ l₂ θ₂ φ < 0 := by unfold margin; linarith
  have hpos : 0 < (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inl x0) ^ 2 *
      (mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inr y0) ^ 2 /
        (det2 n₁ n₂ l₁ θ₁ l₂ θ₂ φ ^ 2 * (1 - φ ^ 2) ^ 2) := by
    have : 0 < 1 - φ ^ 2 := by linarith
    positivity
  have := graph_margin n₁ n₂ (l₁ := l₁) (θ₁ := θ₁) (l₂ := l₂) (θ₂ := θ₂)
    ((mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inl x0)) ((mod2 n₁ n₂ hl₁ hl₂ hθ₁ hθ₂ hφ).w (.inr y0)) hφ2
  have := mul_neg_of_neg_of_pos hm hpos
  linarith

end Factor

/-! ## Part C: consequences -/

section Consequences

/-- **Adding items to a factor never hurts.** If modularity recovers the factors with `n₂` items
on the second factor, it still does with `n₂ + 1` items of the same quality. -/
theorem more_items_help (n₁ n₂ : ℕ) {l₁ θ₁ l₂ θ₂ φ : ℝ} (hθ₁ : 0 < θ₁) (hθ₂ : 0 < θ₂)
    (hφ2 : φ ^ 2 ≤ 1) (hn₁ : 1 ≤ n₁) (hn₂ : 1 ≤ n₂)
    (h : 0 < margin n₁ n₂ l₁ θ₁ l₂ θ₂ φ) : 0 < margin n₁ (n₂ + 1) l₁ θ₁ l₂ θ₂ φ := by
  unfold margin S₁ S₂ at *
  push_cast at *
  have h1 : (1 : ℝ) ≤ n₁ := by exact_mod_cast hn₁
  have h2 : (1 : ℝ) ≤ n₂ := by exact_mod_cast hn₂
  set u := 1 - φ ^ 2 with hu
  have hu0 : 0 ≤ u := by linarith
  set t := l₂ ^ 2 / θ₂ with ht
  have ht0 : 0 ≤ t := by positivity
  set A := ((n₁ : ℝ) - 1) * (1 + n₁ * (l₁ ^ 2 / θ₁) * u) with hA
  have hA0 : 0 ≤ A := by
    have : 0 ≤ (n₁ : ℝ) - 1 := by linarith
    have : 0 ≤ (n₁ : ℝ) * (l₁ ^ 2 / θ₁) * u := by positivity
    positivity
  set c := (n₁ : ℝ) * φ ^ 2 with hc
  have hc0 : 0 ≤ c := by positivity
  have hgiven : c * n₂ < A * ((n₂ - 1) * (1 + n₂ * t * u)) := by
    have : (n₁ - 1 : ℝ) * (n₂ - 1) * (1 + n₁ * (l₁ ^ 2 / θ₁) * u) * (1 + n₂ * t * u)
        = A * ((n₂ - 1) * (1 + n₂ * t * u)) := by rw [hA]; ring
    nlinarith
  have hgoal : c * (n₂ + 1) < A * (n₂ * (1 + (n₂ + 1) * t * u)) := by
    -- multiply through by n₂ > 0
    have hn2 : (0 : ℝ) < n₂ := by linarith
    have key : A * ((n₂ - 1) * (1 + n₂ * t * u)) * (n₂ + 1) ≤
        A * (n₂ * (1 + (n₂ + 1) * t * u)) * n₂ := by
      have : ((n₂ : ℝ) - 1) * (1 + n₂ * t * u) * (n₂ + 1) ≤ n₂ * (1 + (n₂ + 1) * t * u) * n₂ := by
        have htu : 0 ≤ t * u := by positivity
        have e : (n₂ : ℝ) * (1 + (n₂ + 1) * t * u) * n₂ - (n₂ - 1) * (1 + n₂ * t * u) * (n₂ + 1)
            = 1 + ((n₂ : ℝ) ^ 2 + n₂) * (t * u) := by ring
        have : 0 ≤ 1 + ((n₂ : ℝ) ^ 2 + n₂) * (t * u) := by positivity
        linarith
      calc A * ((n₂ - 1) * (1 + n₂ * t * u)) * (n₂ + 1)
          = A * (((n₂ : ℝ) - 1) * (1 + n₂ * t * u) * (n₂ + 1)) := by ring
        _ ≤ A * (n₂ * (1 + (n₂ + 1) * t * u) * n₂) := mul_le_mul_of_nonneg_left this hA0
        _ = A * (n₂ * (1 + (n₂ + 1) * t * u)) * n₂ := by ring
    have : c * (n₂ + 1) * n₂ < A * (n₂ * (1 + (n₂ + 1) * t * u)) * n₂ := by
      have hpos : (0 : ℝ) < n₂ + 1 := by linarith
      calc c * (n₂ + 1) * n₂ = c * n₂ * (n₂ + 1) := by ring
        _ < A * ((n₂ - 1) * (1 + n₂ * t * u)) * (n₂ + 1) := mul_lt_mul_of_pos_right hgiven hpos
        _ ≤ _ := key
    exact lt_of_mul_lt_mul_right this hn2.le
  have : (n₁ - 1 : ℝ) * (n₂ + 1 - 1) * (1 + n₁ * (l₁ ^ 2 / θ₁) * u) * (1 + (n₂ + 1) * t * u)
      = A * (n₂ * (1 + (n₂ + 1) * t * u)) := by rw [hA]; ring
  nlinarith

/-- The polynomial inequality behind `balanced_best`, with `P(n) = (n - 1)(1 + n v)`:
`a (a + 2 + k) P(a + 1) P(a + 1 + k) - (a + 1)(a + 1 + k) P(a) P(a + 2 + k) > 0`. -/
private lemma balance_poly (a k v : ℝ) (ha : 0 ≤ a) (hk : 0 ≤ k) (hv : 0 ≤ v) :
    0 < a * (a + 2 + k) * ((a * (1 + (a + 1) * v)) * ((a + k) * (1 + (a + 1 + k) * v)))
      - (a + 1) * (a + 1 + k) * (((a - 1) * (1 + a * v)) * ((a + 1 + k) * (1 + (a + 2 + k) * v))) := by
  have e : a * (a + 2 + k) * ((a * (1 + (a + 1) * v)) * ((a + k) * (1 + (a + 1 + k) * v)))
      - (a + 1) * (a + 1 + k) * (((a - 1) * (1 + a * v)) * ((a + 1 + k) * (1 + (a + 2 + k) * v)))
      = (k + 1) * (a ^ 4 * v ^ 2 + 2 * a ^ 3 * k * v ^ 2 + 4 * a ^ 3 * v ^ 2 + a ^ 2 * k ^ 2 * v ^ 2
          + 5 * a ^ 2 * k * v ^ 2 + 5 * a ^ 2 * v ^ 2 + 4 * a ^ 2 * v + a * k ^ 2 * v ^ 2
          + 3 * a * k * v ^ 2 + 4 * a * k * v + 2 * a * v ^ 2 + 6 * a * v + 2 * a + k ^ 2 * v
          + 3 * k * v + k + 2 * v + 1) := by ring
  rw [e]; positivity

private lemma balance_real (a k v c : ℝ) (ha : 0 ≤ a) (hk : 0 ≤ k) (hv : 0 ≤ v) (hc : 0 ≤ c)
    (h : a * (a + 2 + k) * c < ((a - 1) * (1 + a * v)) * ((a + 1 + k) * (1 + (a + 2 + k) * v))) :
    (a + 1) * (a + 1 + k) * c < (a * (1 + (a + 1) * v)) * ((a + k) * (1 + (a + 1 + k) * v)) := by
  have hD := balance_poly a k v ha hk hv
  rcases eq_or_lt_of_le ha with h0 | hpos
  · subst h0
    exfalso
    have : 0 < (0 + 1 + k) * (1 + (0 + 2 + k) * v) := by positivity
    nlinarith
  · have hm : 0 < (a + 1) * (a + 1 + k) := by positivity
    have hab : 0 < a * (a + 2 + k) := by positivity
    have step := mul_lt_mul_of_pos_left h hm
    have : a * (a + 2 + k) * ((a + 1) * (a + 1 + k) * c) <
        a * (a + 2 + k) * ((a * (1 + (a + 1) * v)) * ((a + k) * (1 + (a + 1 + k) * v))) := by
      nlinarith
    exact lt_of_mul_lt_mul_left this hab.le

/-- **For a fixed number of equally good items, the balanced split is best.** If the factors
have the same item quality and `n₁ + 2 ≤ n₂`, moving one item from the larger factor to the
smaller one preserves recovery. -/
theorem balanced_best (n₁ n₂ : ℕ) {l θ φ : ℝ} (hθ : 0 < θ) (hφ2 : φ ^ 2 ≤ 1)
    (hle : n₁ + 2 ≤ n₂) (h : 0 < margin n₁ n₂ l θ l θ φ) :
    0 < margin (n₁ + 1) (n₂ - 1) l θ l θ φ := by
  obtain ⟨k, rfl⟩ : ∃ k, n₂ = n₁ + 2 + k := ⟨n₂ - (n₁ + 2), by omega⟩
  have hsub : (n₁ + 2 + k - 1 : ℕ) = n₁ + 1 + k := by omega
  rw [hsub]
  unfold margin S₁ S₂ at *
  push_cast at *
  have ha0 : (0 : ℝ) ≤ n₁ := Nat.cast_nonneg _
  have hk0 : (0 : ℝ) ≤ k := Nat.cast_nonneg _
  have hv0 : 0 ≤ l ^ 2 / θ * (1 - φ ^ 2) := by
    have : 0 ≤ 1 - φ ^ 2 := by linarith
    positivity
  have hh : (n₁ : ℝ) * (n₁ + 2 + k) * φ ^ 2 <
      ((n₁ - 1) * (1 + n₁ * (l ^ 2 / θ * (1 - φ ^ 2)))) *
        ((n₁ + 1 + k) * (1 + (n₁ + 2 + k) * (l ^ 2 / θ * (1 - φ ^ 2)))) := by
    have e : ((n₁ : ℝ) - 1) * (n₁ + 2 + k - 1) * (1 + n₁ * (l ^ 2 / θ) * (1 - φ ^ 2)) *
        (1 + (n₁ + 2 + k) * (l ^ 2 / θ) * (1 - φ ^ 2))
        = ((n₁ - 1) * (1 + n₁ * (l ^ 2 / θ * (1 - φ ^ 2)))) *
          ((n₁ + 1 + k) * (1 + (n₁ + 2 + k) * (l ^ 2 / θ * (1 - φ ^ 2)))) := by ring
    linarith
  have := balance_real (n₁ : ℝ) k _ (φ ^ 2) ha0 hk0 hv0 (sq_nonneg φ) hh
  have e : ((n₁ : ℝ) + 1 - 1) * (n₁ + 1 + k - 1) * (1 + (n₁ + 1) * (l ^ 2 / θ) * (1 - φ ^ 2)) *
      (1 + (n₁ + 1 + k) * (l ^ 2 / θ) * (1 - φ ^ 2))
      = ((n₁ : ℝ) * (1 + (n₁ + 1) * (l ^ 2 / θ * (1 - φ ^ 2)))) *
        ((n₁ + k) * (1 + (n₁ + 1 + k) * (l ^ 2 / θ * (1 - φ ^ 2)))) := by ring
  linarith

end Consequences

end EGAU

#print axioms EGAU.uneq_recover
#print axioms EGAU.uneq_fail
#print axioms EGAU.egaU_recover
#print axioms EGAU.egaU_fail
#print axioms EGAU.more_items_help
#print axioms EGAU.balanced_best
