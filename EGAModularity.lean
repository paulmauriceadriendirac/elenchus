import FactorNetworks

/-!
# When can modularity recover correlated factors? An exact population boundary for EGA

Exploratory Graph Analysis (EGA) estimates the number of factors by running modularity-based
community detection on the partial-correlation network. This file proves, in the population:

* `modQ_le`, `modQ_lt` (any weighted graph): if every within-block pair has positive
  modularity-matrix entry `Bᵢⱼ = Wᵢⱼ - kᵢkⱼ/2m` and every between-block pair a negative one,
  then the block partition is the unique maximizer of modularity.
* `two_block_*`: for two equal blocks of `n` nodes, with within weight `a` and between weight
  `b`, the planted partition is the unique modularity maximizer if `n b < (n-1) a`; if
  `n b > (n-1) a`, putting every node in one community scores strictly higher.
* `ega_*`: for two parallel factors (`n` items each, loading `λ`, unique variance `θ`,
  factor correlation `0 ≤ φ < 1`), the population network has exactly this two-block form,
  with between/within ratio `φ / (1 + n t (1 - φ²))`, where `t = λ²/θ`. So modularity
  recovers the two factors iff `n φ < (n - 1)(1 + n t (1 - φ²))`.
-/

open Finset
open scoped Matrix

set_option linter.unusedSectionVars false
set_option linter.deprecated false
set_option linter.unusedSimpArgs false
set_option linter.unusedVariables false
set_option linter.unusedTactic false
set_option linter.unnecessarySeqFocus false

namespace EGA

/-! ## Part A: a general sufficient condition -/

section General

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- Weighted degree. -/
noncomputable def deg (W : ι → ι → ℝ) (i : ι) : ℝ := ∑ j, W i j

/-- Total weight `2m`. -/
noncomputable def total (W : ι → ι → ℝ) : ℝ := ∑ i, deg W i

/-- Modularity matrix `Bᵢⱼ = Wᵢⱼ - kᵢ kⱼ / 2m`. -/
noncomputable def B (W : ι → ι → ℝ) (i j : ι) : ℝ := W i j - deg W i * deg W j / total W

/-- Modularity of a community labelling `c`, times `2m` (so it has the same maximizers). -/
noncomputable def modQ {γ : Type*} [DecidableEq γ] (W : ι → ι → ℝ) (c : ι → γ) : ℝ :=
  ∑ i, ∑ j, if c i = c j then B W i j else 0

variable {β γ : Type*} [DecidableEq β] [DecidableEq γ]

/-- If within-block entries of `B` are positive and between-block entries negative, no
labelling beats the block partition. -/
theorem modQ_le (W : ι → ι → ℝ) (blk : ι → β)
    (hin : ∀ i j, i ≠ j → blk i = blk j → 0 < B W i j)
    (hout : ∀ i j, blk i ≠ blk j → B W i j < 0) (c : ι → γ) :
    modQ W c ≤ modQ W blk := by
  unfold modQ
  refine sum_le_sum fun i _ => sum_le_sum fun j _ => ?_
  by_cases hij : i = j
  · subst hij; simp
  by_cases hb : blk i = blk j
  · have := hin i j hij hb
    rw [if_pos hb]
    split_ifs <;> linarith
  · have := hout i j hb
    rw [if_neg hb]
    split_ifs <;> linarith

/-- ... and any labelling inducing a different partition scores strictly lower. -/
theorem modQ_lt (W : ι → ι → ℝ) (blk : ι → β)
    (hin : ∀ i j, i ≠ j → blk i = blk j → 0 < B W i j)
    (hout : ∀ i j, blk i ≠ blk j → B W i j < 0) (c : ι → γ)
    (hc : ∃ i j, (c i = c j) ≠ (blk i = blk j)) : modQ W c < modQ W blk := by
  obtain ⟨i₀, j₀, hne⟩ := hc
  have hij₀ : i₀ ≠ j₀ := by rintro rfl; simp at hne
  have term_le : ∀ i j, (if c i = c j then B W i j else 0) ≤ (if blk i = blk j then B W i j else 0) := by
    intro i j
    by_cases hij : i = j
    · subst hij; simp
    by_cases hb : blk i = blk j
    · have := hin i j hij hb; rw [if_pos hb]; split_ifs <;> linarith
    · have := hout i j hb; rw [if_neg hb]; split_ifs <;> linarith
  have term_lt : (if c i₀ = c j₀ then B W i₀ j₀ else 0) < (if blk i₀ = blk j₀ then B W i₀ j₀ else 0) := by
    by_cases hb : blk i₀ = blk j₀
    · have := hin i₀ j₀ hij₀ hb
      have hc : ¬ c i₀ = c j₀ := fun h => hne (by simp [h, hb])
      rw [if_pos hb, if_neg hc]; exact this
    · have := hout i₀ j₀ hb
      have hc : c i₀ = c j₀ := by by_contra h; exact hne (by simp [h, hb])
      rw [if_neg hb, if_pos hc]; exact this
  unfold modQ
  apply sum_lt_sum (fun i _ => sum_le_sum fun j _ => term_le i j)
  exact ⟨i₀, mem_univ _, sum_lt_sum (fun j _ => term_le i₀ j) ⟨j₀, mem_univ _, term_lt⟩⟩

end General

/-! ## Part B: two equal blocks -/

section TwoBlock

variable {n : ℕ}

/-- Two blocks of `n` nodes; within weight `a`, between weight `b`, no self-loops. -/
noncomputable def Wab (a b : ℝ) (i j : Fin 2 × Fin n) : ℝ :=
  if i = j then 0 else if i.1 = j.1 then a else b

lemma deg_Wab (a b : ℝ) (i : Fin 2 × Fin n) : deg (Wab a b) i = (n - 1) * a + n * b := by
  have h : ∀ j, Wab a b i j = (if i.1 = j.1 then a else b) - (if i = j then a else 0) := by
    intro j
    unfold Wab
    by_cases hij : i = j
    · subst hij; simp
    · simp [hij]
  unfold deg
  simp only [h, sum_sub_distrib, sum_ite_eq, mem_univ, ite_true, Fintype.sum_prod_type,
    sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul, Fin.sum_univ_two]
  rcases i with ⟨x, k⟩
  fin_cases x <;> simp <;> ring

lemma total_Wab (a b : ℝ) : total (Wab (n := n) a b) = 2 * n * ((n - 1) * a + n * b) := by
  unfold total
  simp only [deg_Wab, sum_const, card_univ, Fintype.card_prod, Fintype.card_fin, nsmul_eq_mul]
  push_cast; ring

lemma B_Wab (a b : ℝ) (hd : 0 < (n - 1) * a + n * b) (hn : 0 < n) (i j : Fin 2 × Fin n) :
    B (Wab a b) i j = Wab a b i j - ((n - 1) * a + n * b) / (2 * n) := by
  unfold B
  rw [deg_Wab, deg_Wab, total_Wab]
  have : (0 : ℝ) < n := by exact_mod_cast hn
  field_simp

/-- **Two equal blocks, recovery.** If `n b < (n-1) a`, the planted partition is the unique
modularity maximizer. -/
theorem two_block_recover (a b : ℝ) (hn : 2 ≤ n) (ha : 0 < a) (hb : 0 ≤ b)
    (h : n * b < (n - 1) * a) {γ : Type*} [DecidableEq γ] (c : Fin 2 × Fin n → γ) :
    modQ (Wab (n := n) a b) c ≤ modQ (Wab (n := n) a b) Prod.fst ∧
      ((∃ i j, (c i = c j) ≠ (i.1 = j.1)) → modQ (Wab (n := n) a b) c < modQ (Wab (n := n) a b) Prod.fst) := by
  have hn' : (2 : ℝ) ≤ n := by exact_mod_cast hn
  have hd : 0 < (n - 1) * a + n * b := by nlinarith
  have hn0 : 0 < n := by omega
  have hin : ∀ i j : Fin 2 × Fin n, i ≠ j → i.1 = j.1 → 0 < B (Wab a b) i j := by
    intro i j hij hb'
    rw [B_Wab a b hd hn0]
    simp only [Wab, hij, hb', ite_false, ite_true]
    rw [sub_pos, div_lt_iff₀ (by positivity)]
    nlinarith
  have hout : ∀ i j : Fin 2 × Fin n, i.1 ≠ j.1 → B (Wab a b) i j < 0 := by
    intro i j hb'
    have hij : i ≠ j := fun h => hb' (by rw [h])
    rw [B_Wab a b hd hn0]
    simp only [Wab, hij, hb', ite_false]
    rw [sub_neg, lt_div_iff₀ (by positivity)]
    nlinarith
  exact ⟨modQ_le _ Prod.fst hin hout c, modQ_lt _ Prod.fst hin hout c⟩

/-- **Two equal blocks, failure.** If `n b > (n-1) a`, one community for everything has
strictly higher modularity than the planted partition. -/
theorem two_block_fail (a b : ℝ) (hn : 2 ≤ n) (ha : 0 < a) (hb : 0 ≤ b)
    (h : (n - 1) * a < n * b) :
    modQ (Wab (n := n) a b) Prod.fst < modQ (Wab (n := n) a b) (fun _ : Fin 2 × Fin n => ()) := by
  have hn' : (2 : ℝ) ≤ n := by exact_mod_cast hn
  have hd : 0 < (n - 1) * a + n * b := by nlinarith
  have hn0 : 0 < n := by omega
  have hcross : ∀ i j : Fin 2 × Fin n, i.1 ≠ j.1 → 0 < B (Wab a b) i j := by
    intro i j hb'
    have hij : i ≠ j := fun h => hb' (by rw [h])
    rw [B_Wab a b hd hn0]
    simp only [Wab, hij, hb', ite_false]
    rw [sub_pos, div_lt_iff₀ (by positivity)]
    nlinarith
  have term_le : ∀ i j : Fin 2 × Fin n, (if i.1 = j.1 then B (Wab a b) i j else 0) ≤
      (if (fun _ : Fin 2 × Fin n => ()) i = (fun _ : Fin 2 × Fin n => ()) j then B (Wab a b) i j else 0) := by
    intro i j
    by_cases hb' : i.1 = j.1
    · simp [hb']
    · simp only [hb', ite_false, ite_true]; exact (hcross i j hb').le
  unfold modQ
  have i0 : Fin n := ⟨0, by omega⟩
  apply sum_lt_sum (fun i _ => sum_le_sum fun j _ => term_le i j)
  refine ⟨(0, i0), mem_univ _, sum_lt_sum (fun j _ => term_le _ j) ⟨(1, i0), mem_univ _, ?_⟩⟩
  have h01 : ((0, i0) : Fin 2 × Fin n).1 ≠ ((1, i0) : Fin 2 × Fin n).1 := by simp
  simp only [h01, ite_false, ite_true]
  exact hcross _ _ h01

end TwoBlock


/-! ## Part C: two parallel correlated factors -/

section Parallel

open FactorNetworks

/-- Correlation matrix of two factors. -/
def Phi2 (φ : ℝ) : Matrix (Fin 2) (Fin 2) ℝ := !![1, φ; φ, 1]

lemma Phi2_pd {φ : ℝ} (hφ : |φ| < 1) : (Phi2 φ).PosDef := by
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  rw [Matrix.posDef_iff_dotProduct_mulVec]
  refine ⟨?_, fun x hx => ?_⟩
  · ext i j; fin_cases i <;> fin_cases j <;> simp [Phi2]
  · have hx' : x 0 ≠ 0 ∨ x 1 ≠ 0 := by
      by_contra h
      push Not at h
      exact hx (by ext i; fin_cases i <;> simp [h.1, h.2])
    simp only [Phi2, Matrix.mulVec, dotProduct, Fin.sum_univ_two, star_trivial,
      Matrix.cons_val', Matrix.cons_val_zero, Matrix.cons_val_one, Matrix.of_apply,
      Matrix.cons_val_fin_one, Matrix.empty_val']
    rcases hx' with h | h
    · have := mul_pos (sub_pos.2 hφ2) (pow_pos (abs_pos.2 h) 2)
      rw [sq_abs] at this
      nlinarith [sq_nonneg (x 1 + φ * x 0)]
    · have := mul_pos (sub_pos.2 hφ2) (pow_pos (abs_pos.2 h) 2)
      rw [sq_abs] at this
      nlinarith [sq_nonneg (x 0 + φ * x 1)]

variable (n : ℕ) {l θ φ : ℝ} (hl : 0 < l) (hθ : 0 < θ) (hφ : |φ| < 1)

/-- Two parallel factors: `n` items each, all with loading `l` and unique variance `θ`;
factor correlation `φ`. -/
noncomputable def par : SSModel (Fin 2 × Fin n) (Fin 2) where
  blk := Prod.fst
  lam := fun _ => l
  theta := fun _ => θ
  Phi := Phi2 φ
  lam_pos := fun _ => hl
  theta_pos := fun _ => hθ
  Phi_pd := Phi2_pd hφ

lemma par_Sb (b : Fin 2) : (par n hl hθ hφ).Sb b = n * (l ^ 2 / θ) := by
  unfold SSModel.Sb SSModel.t
  rw [sum_filter, Fintype.sum_prod_type, Fin.sum_univ_two]
  fin_cases b <;> simp [par]

/-- Diagonal entry of `Φ⁻¹ + D`. -/
noncomputable def αp (n : ℕ) (l θ φ : ℝ) : ℝ := 1 / (1 - φ ^ 2) + n * (l ^ 2 / θ)
/-- Minus the off-diagonal entry of `Φ⁻¹ + D`. -/
noncomputable def βp (φ : ℝ) : ℝ := φ / (1 - φ ^ 2)
noncomputable def detp (n : ℕ) (l θ φ : ℝ) : ℝ := αp n l θ φ ^ 2 - βp φ ^ 2

include hl hθ hφ in
lemma αβ_pos : 0 < αp n l θ φ - βp φ ∧ 0 < αp n l θ φ + βp φ := by
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have hφ' := abs_lt.1 hφ
  have ht : 0 ≤ l ^ 2 / θ := by positivity
  have hn : (0 : ℝ) ≤ n := Nat.cast_nonneg n
  constructor
  · have : αp n l θ φ - βp φ = 1 / (1 + φ) + n * (l ^ 2 / θ) := by
      have : (1 : ℝ) + φ ≠ 0 := by linarith
      have : (1 : ℝ) - φ ^ 2 ≠ 0 := by linarith
      unfold αp βp; field_simp; ring
    rw [this]; have : 0 < 1 + φ := by linarith
    positivity
  · have : αp n l θ φ + βp φ = 1 / (1 - φ) + n * (l ^ 2 / θ) := by
      have : (1 : ℝ) - φ ≠ 0 := by linarith
      have : (1 : ℝ) - φ ^ 2 ≠ 0 := by linarith
      unfold αp βp; field_simp; ring
    rw [this]; have : 0 < 1 - φ := by linarith
    positivity

include hl hθ hφ in
lemma detp_pos : 0 < detp n l θ φ := by
  obtain ⟨h1, h2⟩ := αβ_pos n hl hθ hφ
  have : detp n l θ φ = (αp n l θ φ - βp φ) * (αp n l θ φ + βp φ) := by unfold detp; ring
  rw [this]; positivity

/-- The closed form of `N = (Φ⁻¹ + D)⁻¹` for two parallel factors. -/
lemma par_N : (par n hl hθ hφ).N =
    !![αp n l θ φ / detp n l θ φ, βp φ / detp n l θ φ;
       βp φ / detp n l θ φ, αp n l θ φ / detp n l θ φ] := by
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have h1 : (1 : ℝ) - φ ^ 2 ≠ 0 := by linarith
  have hdet := (detp_pos n hl hθ hφ).ne'
  have hPinv : (Phi2 φ)⁻¹ = !![1 / (1 - φ ^ 2), -φ / (1 - φ ^ 2); -φ / (1 - φ ^ 2), 1 / (1 - φ ^ 2)] := by
    apply Matrix.inv_eq_right_inv
    rw [Phi2, Matrix.mul_fin_two, Matrix.one_fin_two]
    ext i j; fin_cases i <;> fin_cases j <;> simp <;> field_simp <;> ring
  have hD : (par n hl hθ hφ).D = !![n * (l ^ 2 / θ), 0; 0, n * (l ^ 2 / θ)] := by
    ext i j; fin_cases i <;> fin_cases j <;> simp [SSModel.D, par_Sb]
  have hsum : (par n hl hθ hφ).Phi⁻¹ + (par n hl hθ hφ).D
      = !![αp n l θ φ, -βp φ; -βp φ, αp n l θ φ] := by
    rw [show (par n hl hθ hφ).Phi = Phi2 φ from rfl, hPinv, hD]
    ext i j; fin_cases i <;> fin_cases j <;> simp [αp, βp] <;> ring
  unfold SSModel.N
  rw [hsum]
  apply Matrix.inv_eq_right_inv
  rw [Matrix.mul_fin_two, Matrix.one_fin_two]
  ext i j; fin_cases i <;> fin_cases j <;> simp <;> field_simp <;> (try unfold detp) <;> ring

lemma par_N_apply (b c : Fin 2) : (par n hl hθ hφ).N b c =
    if b = c then αp n l θ φ / detp n l θ φ else βp φ / detp n l θ φ := by
  rw [par_N]; fin_cases b <;> fin_cases c <;> simp

/-- All items share the same node factor. -/
lemma par_w (i j : Fin 2 × Fin n) : (par n hl hθ hφ).w i = (par n hl hθ hφ).w j := by
  unfold SSModel.w SSModel.K SSModel.a
  simp only [Matrix.of_apply, ite_true, par_N_apply]
  simp [par]

/-- The population partial-correlation network: edge weights `|ρᵢⱼ|`, no self-loops. -/
noncomputable def Wnet : Fin 2 × Fin n → Fin 2 × Fin n → ℝ :=
  fun i j => if i = j then 0 else |(par n hl hθ hφ).pcor i j|

include hl hθ hφ in
/-- Between/within ratio of the network's edges, in closed form. -/
lemma ratio_eq : βp φ / αp n l θ φ = φ / (1 + n * (l ^ 2 / θ) * (1 - φ ^ 2)) := by
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have h1 : (1 : ℝ) - φ ^ 2 ≠ 0 := by linarith
  have : 0 < 1 + n * (l ^ 2 / θ) * (1 - φ ^ 2) := by
    have : 0 < 1 - φ ^ 2 := by linarith
    positivity
  unfold αp βp; field_simp

lemma Wnet_eq (hn : 0 < n) (hφ0 : 0 ≤ φ) :
    Wnet n hl hθ hφ = Wab
      (αp n l θ φ / detp n l θ φ * (par n hl hθ hφ).w (0, ⟨0, hn⟩) ^ 2)
      (βp φ / detp n l θ φ * (par n hl hθ hφ).w (0, ⟨0, hn⟩) ^ 2) := by
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have hdet := detp_pos n hl hθ hφ
  have hα : 0 < αp n l θ φ := by
    obtain ⟨h1, h2⟩ := αβ_pos n hl hθ hφ; linarith
  have hβ : 0 ≤ βp φ := by unfold βp; exact div_nonneg hφ0 (by linarith)
  funext i j
  unfold Wnet Wab
  by_cases hij : i = j
  · simp [hij]
  rw [if_neg hij, if_neg hij, (par n hl hθ hφ).pcor_eq hij, par_N_apply,
    par_w n hl hθ hφ i (0, ⟨0, hn⟩), par_w n hl hθ hφ j (0, ⟨0, hn⟩)]
  have hw := (par n hl hθ hφ).w_pos (0, ⟨0, hn⟩)
  show |(if i.1 = j.1 then _ else _) * _ * _| = if i.1 = j.1 then _ else _
  split_ifs
  · rw [abs_of_nonneg (by positivity)]; ring
  · rw [abs_of_nonneg (by positivity)]; ring

include hφ in
lemma cond_iff (hn : 2 ≤ n) :
    n * φ < (n - 1) * (1 + n * (l ^ 2 / θ) * (1 - φ ^ 2)) ↔
      n * βp φ < (n - 1) * αp n l θ φ := by
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have h1 : 0 < 1 - φ ^ 2 := by linarith
  have key : (n - 1) * αp n l θ φ - n * βp φ
      = ((n - 1) * (1 + n * (l ^ 2 / θ) * (1 - φ ^ 2)) - n * φ) / (1 - φ ^ 2) := by
    unfold αp βp; field_simp
  constructor
  · intro h
    have : 0 < (n - 1) * αp n l θ φ - n * βp φ := by rw [key]; exact div_pos (by linarith) h1
    linarith
  · intro h
    have : 0 < ((n - 1) * (1 + n * (l ^ 2 / θ) * (1 - φ ^ 2)) - n * φ) / (1 - φ ^ 2) := by
      rw [← key]; linarith
    have := (div_pos_iff_of_pos_right h1).1 this
    linarith

/-- **Theorem (EGA recovers the factors).** Two parallel factors with `n ≥ 2` items each,
factor correlation `0 ≤ φ < 1`, and `t = λ²/θ`. If `n φ < (n - 1)(1 + n t (1 - φ²))`, the
factor partition maximizes modularity of the population partial-correlation network, and
every other partition scores strictly lower. -/
theorem ega_recover (hn : 2 ≤ n) (hφ0 : 0 ≤ φ)
    (h : n * φ < (n - 1) * (1 + n * (l ^ 2 / θ) * (1 - φ ^ 2)))
    {γ : Type*} [DecidableEq γ] (c : Fin 2 × Fin n → γ) :
    modQ (Wnet n hl hθ hφ) c ≤ modQ (Wnet n hl hθ hφ) Prod.fst ∧
      ((∃ i j, (c i = c j) ≠ (i.1 = j.1)) →
        modQ (Wnet n hl hθ hφ) c < modQ (Wnet n hl hθ hφ) Prod.fst) := by
  have hn0 : 0 < n := by omega
  have hdet := detp_pos n hl hθ hφ
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have hα : 0 < αp n l θ φ := by obtain ⟨h1, h2⟩ := αβ_pos n hl hθ hφ; linarith
  have hβ : 0 ≤ βp φ := by unfold βp; exact div_nonneg hφ0 (by linarith)
  have hw := (par n hl hθ hφ).w_pos (0, ⟨0, hn0⟩)
  rw [Wnet_eq n hl hθ hφ hn0 hφ0]
  have hc := (cond_iff n hφ hn).1 h
  refine two_block_recover _ _ hn (by positivity) (by positivity) ?_ c
  have hpos : 0 < (par n hl hθ hφ).w (0, ⟨0, hn0⟩) ^ 2 / detp n l θ φ := by positivity
  have := mul_lt_mul_of_pos_right hc hpos
  calc (n : ℝ) * (βp φ / detp n l θ φ * (par n hl hθ hφ).w (0, ⟨0, hn0⟩) ^ 2)
      = n * βp φ * ((par n hl hθ hφ).w (0, ⟨0, hn0⟩) ^ 2 / detp n l θ φ) := by ring
    _ < (n - 1) * αp n l θ φ * ((par n hl hθ hφ).w (0, ⟨0, hn0⟩) ^ 2 / detp n l θ φ) := this
    _ = (n - 1) * (αp n l θ φ / detp n l θ φ * (par n hl hθ hφ).w (0, ⟨0, hn0⟩) ^ 2) := by ring

/-- **Theorem (EGA fails).** If `n φ > (n - 1)(1 + n t (1 - φ²))`, the single-community
partition has strictly higher modularity than the true factor partition, even with infinite
data. -/
theorem ega_fail (hn : 2 ≤ n) (hφ0 : 0 ≤ φ)
    (h : (n - 1) * (1 + n * (l ^ 2 / θ) * (1 - φ ^ 2)) < n * φ) :
    modQ (Wnet n hl hθ hφ) Prod.fst < modQ (Wnet n hl hθ hφ) (fun _ : Fin 2 × Fin n => ()) := by
  have hn0 : 0 < n := by omega
  have hdet := detp_pos n hl hθ hφ
  have hφ2 : φ ^ 2 < 1 := (sq_lt_one_iff_abs_lt_one φ).2 hφ
  have h1 : 0 < 1 - φ ^ 2 := by linarith
  have hα : 0 < αp n l θ φ := by obtain ⟨h1, h2⟩ := αβ_pos n hl hθ hφ; linarith
  have hβ : 0 ≤ βp φ := by unfold βp; exact div_nonneg hφ0 (by linarith)
  have hw := (par n hl hθ hφ).w_pos (0, ⟨0, hn0⟩)
  rw [Wnet_eq n hl hθ hφ hn0 hφ0]
  have key : n * βp φ - (n - 1) * αp n l θ φ
      = (n * φ - (n - 1) * (1 + n * (l ^ 2 / θ) * (1 - φ ^ 2))) / (1 - φ ^ 2) := by
    unfold αp βp; field_simp
  have hc : (n - 1) * αp n l θ φ < n * βp φ := by
    have : 0 < n * βp φ - (n - 1) * αp n l θ φ := by rw [key]; exact div_pos (by linarith) h1
    linarith
  refine two_block_fail _ _ hn (by positivity) (by positivity) ?_
  have hpos : 0 < (par n hl hθ hφ).w (0, ⟨0, hn0⟩) ^ 2 / detp n l θ φ := by positivity
  have := mul_lt_mul_of_pos_right hc hpos
  calc ((n : ℝ) - 1) * (αp n l θ φ / detp n l θ φ * (par n hl hθ hφ).w (0, ⟨0, hn0⟩) ^ 2)
      = (n - 1) * αp n l θ φ * ((par n hl hθ hφ).w (0, ⟨0, hn0⟩) ^ 2 / detp n l θ φ) := by ring
    _ < n * βp φ * ((par n hl hθ hφ).w (0, ⟨0, hn0⟩) ^ 2 / detp n l θ φ) := this
    _ = n * (βp φ / detp n l θ φ * (par n hl hθ hφ).w (0, ⟨0, hn0⟩) ^ 2) := by ring

end Parallel

end EGA

#print axioms EGA.modQ_lt
#print axioms EGA.two_block_recover
#print axioms EGA.two_block_fail
#print axioms EGA.ega_recover
#print axioms EGA.ega_fail
#print axioms EGA.ratio_eq
