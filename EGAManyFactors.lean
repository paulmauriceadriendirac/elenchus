import EGAMultiFactor

/-!
# EGA with any number of factors of unequal size

`EGAUnequal` settles two factors of unequal size. This file treats any number of factors.

**Part A (any graph with homogeneous blocks).** Blocks of arbitrary sizes `n_b`, weight `κ b c`
between a node of block `b` and a node of block `c`, no self-loops. Let `d_b` be the degree of a
node in block `b` and `T` the total weight.

* `within_of_between`: if no merge of two blocks helps, then `T (n_b - 1) κ_bb ≥ n_b d_b²`. So the
  conditions that keep blocks from splitting follow from the conditions that keep them from
  merging.
* `planted_iff`: the planted partition is the unique modularity maximizer, among **all**
  partitions, iff `κ b c · T < d_b · d_c` for every pair of blocks. Only merges have to be checked.
* `merge_gain`: merging blocks `b` and `c` changes modularity (times `2m`) by
  `2 n_b n_c (κ b c - d_b d_c / T)`.
* `singleton_never`: a block with a single node is never recovered.

**Part B (factor models).** `ega_iff`: the same criterion for the population partial-correlation
network of any simple-structure model with parallel items within factors, for any number of
factors, any sizes, any item quality per factor and any positive-definite factor correlations.

**Part C (long scales break short ones).** `K ≥ 3` factors with a common correlation `0 < φ < 1`.

* `long_scale_breaks`: an explicit length for factor `m` beyond which merging two *other* factors
  `k` and `l` scores strictly higher than the true partition.
* `eventually_breaks`: so, with all other factors fixed, lengthening one factor always ends in
  failure. With two factors the opposite holds: more items never hurt (`EGAU.more_items_help`).

This is the resolution limit of modularity (Fortunato and Barthélemy 2007) inside a factor model:
better measurement of one factor adds total weight, and modularity then stops resolving the others.
-/

open Finset

set_option linter.unusedSectionVars false
set_option linter.deprecated false
set_option linter.unusedSimpArgs false
set_option linter.unusedVariables false
set_option linter.unusedTactic false
set_option linter.unnecessarySeqFocus false

namespace EGAM

open EGA

/-! ## Part A: graphs with homogeneous blocks -/

section Graph

variable {ι β : Type*} [Fintype ι] [DecidableEq ι] [Fintype β] [DecidableEq β]
  (κ : β → β → ℝ) (blk : ι → β)

/-- Weight `κ b c` between different nodes of blocks `b` and `c`, no self-loops. -/
noncomputable def Wk (i j : ι) : ℝ := if i = j then 0 else κ (blk i) (blk j)

/-- Number of nodes in block `b`. -/
def sz (b : β) : ℕ := (univ.filter fun i => blk i = b).card

/-- Degree of a node in block `b`. -/
noncomputable def dg (b : β) : ℝ := ∑ c, (sz blk c : ℝ) * κ b c - κ b b

/-- Total weight `T = 2m`. -/
noncomputable def vol : ℝ := ∑ b, (sz blk b : ℝ) * dg κ blk b

lemma sum_blk (f : β → ℝ) : ∑ i, f (blk i) = ∑ b, (sz blk b : ℝ) * f b := by
  rw [← sum_fiberwise univ blk (fun i => f (blk i))]
  refine sum_congr rfl fun b _ => ?_
  rw [sum_congr rfl (fun i hi => by rw [(mem_filter.1 hi).2] : ∀ i ∈ univ.filter (fun i => blk i = b),
    f (blk i) = f b), sum_const, nsmul_eq_mul, sz]

lemma deg_Wk (i : ι) : deg (Wk κ blk) i = dg κ blk (blk i) := by
  have h : ∀ j, Wk κ blk i j = κ (blk i) (blk j) - (if i = j then κ (blk i) (blk i) else 0) := by
    intro j
    unfold Wk
    by_cases hij : i = j
    · subst hij; simp
    · simp [hij]
  unfold deg dg
  rw [sum_congr rfl fun j _ => h j, sum_sub_distrib, sum_blk blk (fun c => κ (blk i) c)]
  simp

lemma total_Wk : total (Wk κ blk) = vol κ blk := by
  unfold total vol
  rw [sum_congr rfl fun i _ => deg_Wk κ blk i, sum_blk blk (dg κ blk)]

lemma B_Wk {i j : ι} (hij : i ≠ j) : B (Wk κ blk) i j =
    κ (blk i) (blk j) - dg κ blk (blk i) * dg κ blk (blk j) / vol κ blk := by
  unfold B
  rw [deg_Wk, deg_Wk, total_Wk, Wk, if_neg hij]

variable {κ blk}

/-- **No merge helps ⟹ no split helps.** -/
theorem within_of_between (h : ∀ b c, b ≠ c → κ b c * vol κ blk ≤ dg κ blk b * dg κ blk c) (b : β) :
    (sz blk b : ℝ) * dg κ blk b ^ 2 ≤ ((sz blk b : ℝ) - 1) * κ b b * vol κ blk := by
  have h1 : ∑ c ∈ univ.erase b, (sz blk c : ℝ) * (κ b c * vol κ blk) ≤
      ∑ c ∈ univ.erase b, (sz blk c : ℝ) * (dg κ blk b * dg κ blk c) :=
    sum_le_sum fun c hc => mul_le_mul_of_nonneg_left (h b c (ne_of_mem_erase hc).symm)
      (Nat.cast_nonneg _)
  have e1 : ∑ c ∈ univ.erase b, (sz blk c : ℝ) * (κ b c * vol κ blk) =
      (dg κ blk b + κ b b - sz blk b * κ b b) * vol κ blk := by
    have : ∑ c, (sz blk c : ℝ) * κ b c = dg κ blk b + κ b b := by unfold dg; ring
    rw [← this, ← add_sum_erase univ (fun c => (sz blk c : ℝ) * κ b c) (mem_univ b),
      add_sub_cancel_left, sum_mul]
    exact sum_congr rfl fun c _ => by ring
  have e2 : ∑ c ∈ univ.erase b, (sz blk c : ℝ) * (dg κ blk b * dg κ blk c) =
      dg κ blk b * (vol κ blk - sz blk b * dg κ blk b) := by
    have : vol κ blk = ∑ c, (sz blk c : ℝ) * dg κ blk c := rfl
    rw [this, ← add_sum_erase univ (fun c => (sz blk c : ℝ) * dg κ blk c) (mem_univ b),
      add_sub_cancel_left, mul_sum]
    exact sum_congr rfl fun c _ => by ring
  rw [e1, e2] at h1
  nlinarith

/-- Labelling that merges block `c` into block `b`. -/
def merge (blk : ι → β) (b c : β) (i : ι) : β := if blk i = c then b else blk i

/-- **Gain from a merge.** -/
theorem merge_gain (hsym : ∀ b c, κ b c = κ c b) {b c : β} (hbc : b ≠ c) :
    modQ (Wk κ blk) (merge blk b c) - modQ (Wk κ blk) blk =
      2 * (sz blk b * sz blk c) * (κ b c - dg κ blk b * dg κ blk c / vol κ blk) := by
  set g : β → β → ℝ := fun x y => if (x = b ∧ y = c) ∨ (x = c ∧ y = b) then
    κ x y - dg κ blk x * dg κ blk y / vol κ blk else 0 with hg
  have hterm : ∀ i j, (if merge blk b c i = merge blk b c j then B (Wk κ blk) i j else 0) -
      (if blk i = blk j then B (Wk κ blk) i j else 0) = g (blk i) (blk j) := by
    intro i j
    by_cases hij : i = j
    · subst hij
      have : ¬ ((blk i = b ∧ blk i = c) ∨ (blk i = c ∧ blk i = b)) := by
        rintro (⟨h1, h2⟩ | ⟨h1, h2⟩) <;> exact hbc (by rw [← h1, ← h2])
      simp [hg, this]
    · rw [B_Wk κ blk hij]
      simp only [hg, merge]
      by_cases hib : blk i = b <;> by_cases hic : blk i = c <;> by_cases hjb : blk j = b <;>
        by_cases hjc : blk j = c <;> simp_all [eq_comm]
  have hsum : modQ (Wk κ blk) (merge blk b c) - modQ (Wk κ blk) blk =
      ∑ i, ∑ j, g (blk i) (blk j) := by
    unfold modQ
    rw [← sum_sub_distrib]
    refine sum_congr rfl fun i _ => ?_
    rw [← sum_sub_distrib]
    exact sum_congr rfl fun j _ => hterm i j
  rw [hsum, sum_congr rfl fun i _ => sum_blk blk (g (blk i)),
    sum_blk blk (fun x => ∑ y, (sz blk y : ℝ) * g x y)]
  have hrow : ∀ x, ∑ y, (sz blk y : ℝ) * g x y =
      (if x = b then (sz blk c : ℝ) * (κ b c - dg κ blk b * dg κ blk c / vol κ blk) else 0) +
      (if x = c then (sz blk b : ℝ) * (κ b c - dg κ blk b * dg κ blk c / vol κ blk) else 0) := by
    intro x
    by_cases hxb : x = b
    · subst hxb
      rw [sum_eq_single c]
      · simp [hg, hbc]
      · intro y _ hy; simp [hg, hy, hbc]
      · intro h; exact absurd (mem_univ c) h
    · by_cases hxc : x = c
      · subst hxc
        rw [sum_eq_single b]
        · simp only [hg, hbc.symm, hxb, true_and, false_and, or_true, ite_true, ite_false,
            false_or, zero_add]
          rw [hsym x b]; ring
        · intro y _ hy; simp [hg, hy, hxb]
        · intro h; exact absurd (mem_univ b) h
      · simp [hg, hxb, hxc]
  rw [sum_congr rfl fun x _ => by rw [hrow x]]
  simp only [mul_add, sum_add_distrib, mul_ite, mul_zero, sum_ite_eq', mem_univ, ite_true]
  ring

variable (κ blk) in
/-- The planted partition is the unique maximizer of modularity among all partitions. -/
def Recovered {ι β : Type*} [Fintype ι] [DecidableEq ι] [DecidableEq β] (W : ι → ι → ℝ)
    (blk : ι → β) : Prop :=
  ∀ (γ : Type) [DecidableEq γ] (c : ι → γ), (∃ i j, (c i = c j) ≠ (blk i = blk j)) →
    modQ W c < modQ W blk

/-- **Recovery.** If no merge of two blocks helps, the planted partition beats every other
partition. -/
theorem planted_recover (hd : ∀ b, 0 < dg κ blk b) (hT : 0 < vol κ blk)
    (h : ∀ b c, b ≠ c → κ b c * vol κ blk < dg κ blk b * dg κ blk c)
    {γ : Type*} [DecidableEq γ] (c : ι → γ) :
    modQ (Wk κ blk) c ≤ modQ (Wk κ blk) blk ∧
      ((∃ i j, (c i = c j) ≠ (blk i = blk j)) → modQ (Wk κ blk) c < modQ (Wk κ blk) blk) := by
  have hin : ∀ i j, i ≠ j → blk i = blk j → 0 < B (Wk κ blk) i j := by
    intro i j hij hb
    rw [B_Wk κ blk hij, ← hb, sub_pos, div_lt_iff₀ hT]
    have hw := within_of_between (fun b c hbc => (h b c hbc).le) (blk i)
    have h2 : (2 : ℝ) ≤ sz blk (blk i) := by
      have : ({i, j} : Finset ι) ⊆ univ.filter fun k => blk k = blk i := by
        intro k hk
        simp only [mem_insert, mem_singleton] at hk
        rcases hk with rfl | rfl <;> simp [hb]
      have := card_le_card this
      rw [card_pair hij] at this
      exact_mod_cast this
    have hdp := pow_pos (hd (blk i)) 2
    have h3 : ((sz blk (blk i) : ℝ) - 1) * dg κ blk (blk i) ^ 2 <
        ((sz blk (blk i) : ℝ) - 1) * (κ (blk i) (blk i) * vol κ blk) := by nlinarith
    have := lt_of_mul_lt_mul_left h3 (by linarith)
    nlinarith
  have hout : ∀ i j, blk i ≠ blk j → B (Wk κ blk) i j < 0 := by
    intro i j hb
    rw [B_Wk κ blk (fun e => hb (by rw [e])), sub_neg, lt_div_iff₀ hT]
    exact h _ _ hb
  exact ⟨modQ_le _ blk hin hout c, modQ_lt _ blk hin hout c⟩

end Graph

section Iff

variable {ι β : Type} [Fintype ι] [DecidableEq ι] [Fintype β] [DecidableEq β]
  {κ : β → β → ℝ} {blk : ι → β}

/-- **Theorem (only merges matter).** In a graph with homogeneous blocks of any sizes, the
planted partition is the unique modularity maximizer among all partitions iff no merge of two
blocks helps: `κ b c · T < d_b · d_c` for all `b ≠ c`. -/
theorem planted_iff (hsym : ∀ b c, κ b c = κ c b) (hsz : ∀ b, 1 ≤ sz blk b)
    (hd : ∀ b, 0 < dg κ blk b) (hT : 0 < vol κ blk) :
    Recovered (Wk κ blk) blk ↔
      ∀ b c, b ≠ c → κ b c * vol κ blk < dg κ blk b * dg κ blk c := by
  refine ⟨fun hrec b c hbc => ?_, fun h γ _ c => (planted_recover hd hT h c).2⟩
  by_contra hle
  obtain ⟨i, hi⟩ := card_pos.1 (hsz b)
  obtain ⟨j, hj⟩ := card_pos.1 (hsz c)
  have hi := (mem_filter.1 hi).2
  have hj := (mem_filter.1 hj).2
  have hlt := hrec β (merge blk b c) ⟨i, j, by
    have h1 : merge blk b c i = merge blk b c j := by simp [merge, hi, hj, hbc]
    have h2 : blk i ≠ blk j := by rw [hi, hj]; exact hbc
    simp [h1, h2]⟩
  have hg := merge_gain (blk := blk) hsym hbc
  have h0 : 0 ≤ κ b c - dg κ blk b * dg κ blk c / vol κ blk := by
    rw [sub_nonneg, div_le_iff₀ hT]; exact not_lt.1 hle
  have : (0 : ℝ) ≤ 2 * (sz blk b * sz blk c) * (κ b c - dg κ blk b * dg κ blk c / vol κ blk) := by
    positivity
  linarith

/-- **A one-node block is never recovered** (as soon as there is a second block). -/
theorem singleton_never (hsym : ∀ b c, κ b c = κ c b) (hsz : ∀ b, 1 ≤ sz blk b)
    (hd : ∀ b, 0 < dg κ blk b) (hT : 0 < vol κ blk) {b : β} (hb : sz blk b = 1) :
    ¬ Recovered (Wk κ blk) blk := by
  intro h
  have := within_of_between (fun b c hbc => ((planted_iff hsym hsz hd hT).1 h b c hbc).le) b
  rw [hb] at this
  have h2 := pow_pos (hd b) 2
  push_cast at this
  linarith

/-- If some merge strictly helps, the planted partition loses to that merge. -/
theorem merge_wins (hsym : ∀ b c, κ b c = κ c b) (hsz : ∀ b, 1 ≤ sz blk b) (hT : 0 < vol κ blk)
    {b c : β} (hbc : b ≠ c) (h : dg κ blk b * dg κ blk c < κ b c * vol κ blk) :
    modQ (Wk κ blk) blk < modQ (Wk κ blk) (merge blk b c) := by
  have hg := merge_gain (blk := blk) hsym hbc
  have h0 : 0 < κ b c - dg κ blk b * dg κ blk c / vol κ blk := by
    rw [sub_pos, div_lt_iff₀ hT]; exact h
  have h1 : (0 : ℝ) < sz blk b := by exact_mod_cast hsz b
  have h2 : (0 : ℝ) < sz blk c := by exact_mod_cast hsz c
  have : (0 : ℝ) < 2 * (sz blk b * sz blk c) *
      (κ b c - dg κ blk b * dg κ blk c / vol κ blk) := by positivity
  linarith

end Iff

/-! ## Part B: factor models with parallel items within factors -/

section Factor

open FactorNetworks

variable {β : Type} [Fintype β] [DecidableEq β] (n : β → ℕ) {l θ : β → ℝ} {Φ : Matrix β β ℝ}
  (hl : ∀ b, 0 < l b) (hθ : ∀ b, 0 < θ b) (hΦ : Φ.PosDef)

/-- Factor `b` has `n b` items, all with loading `l b` and unique variance `θ b`. -/
def mdl : SSModel (Σ b, Fin (n b)) β where
  blk := Sigma.fst
  lam i := l i.1
  theta i := θ i.1
  Phi := Φ
  lam_pos i := hl i.1
  theta_pos i := hθ i.1
  Phi_pd := hΦ

/-- Item signal `t = λ²/θ`. -/
noncomputable def tt (l θ : β → ℝ) (b : β) : ℝ := l b ^ 2 / θ b

include hl hθ in
lemma tt_pos (b : β) : 0 < tt l θ b := by
  unfold tt; have := hl b; have := hθ b; positivity

lemma filter_fst (b : β) : (univ.filter fun i : Σ b, Fin (n b) => i.1 = b) =
    (univ : Finset (Fin (n b))).map ⟨fun k => ⟨b, k⟩, fun x y h => by simpa using h⟩ := by
  ext ⟨x, k⟩
  simp only [mem_filter, mem_univ, true_and, mem_map, Function.Embedding.coeFn_mk]
  constructor
  · rintro rfl; exact ⟨k, rfl⟩
  · rintro ⟨k', h⟩; exact (Sigma.mk.inj_iff.1 h).1.symm

lemma sz_fst (b : β) : sz (Sigma.fst : (Σ b, Fin (n b)) → β) b = n b := by
  unfold sz
  rw [filter_fst, card_map, card_univ, Fintype.card_fin]

lemma mdl_t (i : Σ b, Fin (n b)) : (mdl n hl hθ hΦ).t i = tt l θ i.1 := rfl

/-- Signal sum of factor `b`: `n_b t_b`. -/
lemma mdl_Sb (b : β) : (mdl n hl hθ hΦ).Sb b = n b * tt l θ b := by
  have h : (mdl n hl hθ hΦ).Sb b = ∑ i ∈ univ.filter (fun i : Σ b, Fin (n b) => i.1 = b),
    tt l θ i.1 := rfl
  rw [h, sum_congr rfl (fun i hi => by rw [(mem_filter.1 hi).2] :
    ∀ i ∈ univ.filter (fun i : Σ b, Fin (n b) => i.1 = b), tt l θ i.1 = tt l θ b), sum_const,
    nsmul_eq_mul, filter_fst, card_map, card_univ, Fintype.card_fin]

/-- Node factor of the items of factor `b`. -/
noncomputable def wB (b : β) : ℝ :=
  Real.sqrt (tt l θ b / (1 - (mdl n hl hθ hΦ).N b b * tt l θ b))

lemma mdl_w (i : Σ b, Fin (n b)) : (mdl n hl hθ hΦ).w i = wB n hl hθ hΦ i.1 := by
  have h := (mdl n hl hθ hΦ).w_sq i
  rw [mdl_t] at h
  unfold wB
  rw [← show (mdl n hl hθ hΦ).w i ^ 2 = tt l θ i.1 / (1 - (mdl n hl hθ hΦ).N i.1 i.1 * tt l θ i.1)
    from h, Real.sqrt_sq ((mdl n hl hθ hΦ).w_pos i).le]

/-- The population partial-correlation network: edge weights `|ρᵢⱼ|`, no self-loops. -/
noncomputable def net (i j : Σ b, Fin (n b)) : ℝ :=
  if i = j then 0 else |(mdl n hl hθ hΦ).pcor i j|

/-- Its block weights `|N_bc| w_b w_c`, with `N = (Φ⁻¹ + D)⁻¹`. -/
noncomputable def kap (b c : β) : ℝ :=
  |(mdl n hl hθ hΦ).N b c| * wB n hl hθ hΦ b * wB n hl hθ hΦ c

lemma net_eq : net n hl hθ hΦ = Wk (kap n hl hθ hΦ) Sigma.fst := by
  funext i j
  unfold net Wk
  by_cases hij : i = j
  · simp [hij]
  have hw : ∀ b, 0 ≤ wB n hl hθ hΦ b := fun b => Real.sqrt_nonneg _
  rw [if_neg hij, if_neg hij, (mdl n hl hθ hΦ).pcor_eq hij, mdl_w, mdl_w, abs_mul, abs_mul,
    abs_of_nonneg (hw i.1), abs_of_nonneg (hw j.1)]
  rfl

lemma kap_symm (b c : β) : kap n hl hθ hΦ b c = kap n hl hθ hΦ c b := by
  unfold kap; rw [(mdl n hl hθ hΦ).N_symm b c]; ring

lemma kap_nonneg (b c : β) : 0 ≤ kap n hl hθ hΦ b c := by
  unfold kap wB; positivity

lemma wB_pos {b : β} (hb : 1 ≤ n b) : 0 < wB n hl hθ hΦ b := by
  rw [← mdl_w n hl hθ hΦ ⟨b, ⟨0, hb⟩⟩]; exact (mdl n hl hθ hΦ).w_pos _

lemma kap_diag_pos {b : β} (hb : 1 ≤ n b) : 0 < kap n hl hθ hΦ b b := by
  unfold kap
  have h1 := wB_pos n hl hθ hΦ hb
  have h2 : 0 < |(mdl n hl hθ hΦ).N b b| := abs_pos.2 (mdl n hl hθ hΦ).N_pd.diag_pos.ne'
  positivity

/-- Degree of the items of factor `b`, and total weight, of the model network. -/
noncomputable def dF (b : β) : ℝ := dg (kap n hl hθ hΦ) (Sigma.fst : (Σ b, Fin (n b)) → β) b
noncomputable def vF : ℝ := vol (kap n hl hθ hΦ) (Sigma.fst : (Σ b, Fin (n b)) → β)

lemma dF_ge (b : β) : ((n b : ℝ) - 1) * kap n hl hθ hΦ b b ≤ dF n hl hθ hΦ b := by
  unfold dF dg
  have := single_le_sum (f := fun c => (sz (Sigma.fst : (Σ b, Fin (n b)) → β) c : ℝ) *
    kap n hl hθ hΦ b c) (fun c _ => mul_nonneg (Nat.cast_nonneg _) (kap_nonneg n hl hθ hΦ b c))
    (mem_univ b)
  simp only [sz_fst] at this ⊢
  linarith

lemma dF_nonneg {b : β} (hb : 1 ≤ n b) : 0 ≤ dF n hl hθ hΦ b := by
  have h1 : (1 : ℝ) ≤ n b := by exact_mod_cast hb
  exact (mul_nonneg (by linarith) (kap_nonneg n hl hθ hΦ b b)).trans (dF_ge n hl hθ hΦ b)

lemma dF_pos {b : β} (hb : 2 ≤ n b) : 0 < dF n hl hθ hΦ b := by
  have h1 : (2 : ℝ) ≤ n b := by exact_mod_cast hb
  exact (mul_pos (by linarith) (kap_diag_pos n hl hθ hΦ (by omega))).trans_le
    (dF_ge n hl hθ hΦ b)

lemma vF_ge (hn : ∀ b, 1 ≤ n b) (m : β) :
    (n m : ℝ) * (((n m : ℝ) - 1) * kap n hl hθ hΦ m m) ≤ vF n hl hθ hΦ := by
  unfold vF vol
  have h := single_le_sum (f := fun b => (sz (Sigma.fst : (Σ b, Fin (n b)) → β) b : ℝ) *
    dF n hl hθ hΦ b) (fun b _ => mul_nonneg (Nat.cast_nonneg _) (dF_nonneg n hl hθ hΦ (hn b)))
    (mem_univ m)
  simp only [sz_fst] at h
  simp only [sz_fst]
  exact (mul_le_mul_of_nonneg_left (dF_ge n hl hθ hΦ m) (Nat.cast_nonneg _)).trans h

/-- **Theorem (exact EGA boundary, any number of factors, any sizes, any factor correlations).**
With at least 2 items per factor, modularity recovers the factors in the population iff no merge
of two factors helps. -/
theorem ega_iff [Nonempty β] (hn : ∀ b, 2 ≤ n b) :
    Recovered (net n hl hθ hΦ) Sigma.fst ↔ ∀ b c, b ≠ c →
      kap n hl hθ hΦ b c * vF n hl hθ hΦ < dF n hl hθ hΦ b * dF n hl hθ hΦ c := by
  rw [net_eq]
  have hv : 0 < vF n hl hθ hΦ := by
    obtain ⟨m⟩ := ‹Nonempty β›
    refine lt_of_lt_of_le ?_ (vF_ge n hl hθ hΦ (fun b => by have := hn b; omega) m)
    have h1 : (2 : ℝ) ≤ n m := by exact_mod_cast hn m
    have := kap_diag_pos n hl hθ hΦ (b := m) (by have := hn m; omega)
    have : 0 < (n m : ℝ) - 1 := by linarith
    positivity
  exact planted_iff (kap_symm n hl hθ hΦ)
    (fun b => by rw [sz_fst]; have := hn b; omega) (fun b => dF_pos n hl hθ hΦ (hn b)) hv

end Factor

/-! ## Part C: a long scale breaks the recovery of two others -/

section Long

open FactorNetworks EGAK

variable {K : ℕ} (n : Fin K → ℕ) {l θ : Fin K → ℝ} {φ : ℝ}
  (hl : ∀ b, 0 < l b) (hθ : ∀ b, 0 < θ b) (h0 : 0 ≤ φ) (h1 : φ < 1)

/-- `r_b = 1 / (1/(1 - φ) + n_b t_b)`. -/
noncomputable def rr (l θ : Fin K → ℝ) (φ : ℝ) (b : Fin K) : ℝ := 1 / (1 / (1 - φ) + n b * tt l θ b)

/-- `g = e / (1 - e ∑ r_b)`, with `e = φ / ((1 - φ)(1 + (K - 1)φ))`. -/
noncomputable def gg (l θ : Fin K → ℝ) (φ : ℝ) : ℝ := yK K φ / (1 - yK K φ * ∑ b, rr n l θ φ b)

include h1 in
lemma PhiK_inv (h0 : 0 ≤ φ) (hK : 1 ≤ K) :
    (PhiK (K := K) φ)⁻¹ = M (1 / (1 - φ)) (-yK K φ) := by
  have hK' : (1 : ℝ) ≤ K := by exact_mod_cast hK
  have ha : 0 < 1 - φ := by linarith
  have hb : 0 < 1 + (K - 1) * φ := by nlinarith
  have hy : (1 - φ) * yK K φ * (1 + (K - 1) * φ) = φ := by
    unfold yK
    have ha' := ha.ne'
    have hb' := hb.ne'
    field_simp
  have hinv : (1 - φ) * (1 / (1 - φ)) = 1 := by field_simp
  unfold PhiK
  apply M_inv hinv
  linear_combination (-(1 / (1 - φ))) * hy + (yK K φ * (1 + (K - 1) * φ)) * hinv

include hl hθ h1 in
lemma rr_facts (b : Fin K) : 0 < rr n l θ φ b ∧ rr n l θ φ b ≤ 1 - φ ∧
    (n b * tt l θ b) * rr n l θ φ b ≤ 1 ∧
    rr n l θ φ b * (1 / (1 - φ) + n b * tt l θ b) = 1 := by
  have ha : 0 < 1 - φ := by linarith
  have hc : 0 < 1 / (1 - φ) := by positivity
  have hS : 0 ≤ (n b : ℝ) * tt l θ b := mul_nonneg (Nat.cast_nonneg _) (tt_pos hl hθ b).le
  have hd : 0 < 1 / (1 - φ) + n b * tt l θ b := by linarith
  have he : rr n l θ φ b * (1 / (1 - φ) + n b * tt l θ b) = 1 := by
    unfold rr; exact div_mul_cancel₀ _ hd.ne'
  have hr : 0 < rr n l θ φ b := by unfold rr; positivity
  have hcr : 0 < 1 / (1 - φ) * rr n l θ φ b := by positivity
  refine ⟨hr, ?_, by nlinarith, he⟩
  have hc1 : (1 - φ) * (1 / (1 - φ)) = 1 := by field_simp
  have : rr n l θ φ b * (1 / (1 - φ)) ≤ 1 := by nlinarith
  calc rr n l θ φ b = (1 - φ) * (rr n l θ φ b * (1 / (1 - φ))) := by
        linear_combination (-rr n l θ φ b) * hc1
    _ ≤ (1 - φ) * 1 := mul_le_mul_of_nonneg_left this ha.le
    _ = 1 - φ := mul_one _

include h0 h1 in
lemma e_facts (hK : 1 ≤ K) : 0 ≤ yK K φ ∧ yK K φ * ((1 - φ) * (1 + (K - 1) * φ)) = φ ∧
    0 < 1 + ((K : ℝ) - 1) * φ := by
  have hK' : (1 : ℝ) ≤ K := by exact_mod_cast hK
  have ha : 0 < 1 - φ := by linarith
  have hb : 0 < 1 + ((K : ℝ) - 1) * φ := by nlinarith
  refine ⟨by unfold yK; positivity, ?_, hb⟩
  unfold yK; exact div_mul_cancel₀ _ (by positivity)

include hl hθ h0 h1 in
/-- `1 - e ∑ r_b` is at least `(1 - φ)/(1 + (K - 1)φ)`. -/
lemma den_ge (hK : 1 ≤ K) :
    (1 - φ) / (1 + (K - 1) * φ) ≤ 1 - yK K φ * ∑ b, rr n l θ φ b := by
  obtain ⟨he, heq, hb⟩ := e_facts h0 h1 hK
  have hR : ∑ b, rr n l θ φ b ≤ K * (1 - φ) := by
    calc ∑ b, rr n l θ φ b ≤ ∑ _b : Fin K, (1 - φ) :=
          sum_le_sum fun b _ => (rr_facts n hl hθ h1 b).2.1
      _ = K * (1 - φ) := by rw [sum_const, card_univ, Fintype.card_fin, nsmul_eq_mul]
  have h2 : yK K φ * ∑ b, rr n l θ φ b ≤ yK K φ * (K * (1 - φ)) := mul_le_mul_of_nonneg_left hR he
  have h3 : yK K φ * (K * (1 - φ)) = K * φ / (1 + (K - 1) * φ) := by
    rw [eq_div_iff hb.ne']; linear_combination (K : ℝ) * heq
  have h4 : (1 - φ) / (1 + (K - 1) * φ) = 1 - K * φ / (1 + (K - 1) * φ) := by
    rw [eq_sub_iff_add_eq, ← add_div, div_eq_one_iff_eq hb.ne']; ring
  rw [h4]; linarith

include hl hθ h0 h1 in
lemma gg_facts (hK : 1 ≤ K) : yK K φ ≤ gg n l θ φ ∧ gg n l θ φ * (1 - φ) ^ 2 ≤ φ ∧
    gg n l θ φ * (1 - yK K φ * ∑ b, rr n l θ φ b) = yK K φ := by
  obtain ⟨he, heq, hb⟩ := e_facts h0 h1 hK
  have ha : 0 < 1 - φ := by linarith
  have hden := den_ge n hl hθ h0 h1 hK
  have hd : 0 < 1 - yK K φ * ∑ b, rr n l θ φ b := lt_of_lt_of_le (by positivity) hden
  have hR : 0 ≤ yK K φ * ∑ b, rr n l θ φ b :=
    mul_nonneg he (sum_nonneg fun b _ => (rr_facts n hl hθ h1 b).1.le)
  have hg : gg n l θ φ * (1 - yK K φ * ∑ b, rr n l θ φ b) = yK K φ := by
    unfold gg; exact div_mul_cancel₀ _ hd.ne'
  have hg0 : 0 ≤ gg n l θ φ := by unfold gg; positivity
  refine ⟨by nlinarith, ?_, hg⟩
  have h5 : gg n l θ φ * ((1 - φ) / (1 + (K - 1) * φ)) ≤ yK K φ := by
    rw [← hg]; exact mul_le_mul_of_nonneg_left hden hg0
  have h6 := mul_le_mul_of_nonneg_right h5
    (show 0 ≤ (1 - φ) * (1 + ((K : ℝ) - 1) * φ) by positivity)
  rw [heq] at h6
  have hq : (1 - φ) / (1 + ((K : ℝ) - 1) * φ) * (1 + ((K : ℝ) - 1) * φ) = 1 - φ :=
    div_mul_cancel₀ _ hb.ne'
  calc gg n l θ φ * (1 - φ) ^ 2 = gg n l θ φ * ((1 - φ) / (1 + (K - 1) * φ)) *
        ((1 - φ) * (1 + ((K : ℝ) - 1) * φ)) := by
        linear_combination (-(gg n l θ φ * (1 - φ))) * hq
    _ ≤ φ := h6

/-- **The coupling matrix.** `N_bc = [b = c] r_b + g r_b r_c`. -/
lemma N_formula (hK : 1 ≤ K) (b c : Fin K) : (mdl n hl hθ (PhiK_pd (K := K) h0 h1)).N b c =
    (if b = c then rr n l θ φ b else 0) + gg n l θ φ * rr n l θ φ b * rr n l θ φ c := by
  obtain ⟨-, -, hg⟩ := gg_facts n hl hθ h0 h1 hK
  set F := mdl n hl hθ (PhiK_pd (K := K) h0 h1) with hF
  have hA : F.Phi⁻¹ + F.D = Matrix.of fun b c : Fin K =>
      (if b = c then 1 / (1 - φ) + n b * tt l θ b else 0) - yK K φ := by
    rw [show F.Phi = PhiK φ from rfl, PhiK_inv h1 h0 hK]
    ext b c
    simp only [Matrix.add_apply, M_apply, SSModel.D, Matrix.diagonal_apply, Matrix.of_apply,
      hF, mdl_Sb]
    split_ifs <;> ring
  have hinv : F.N = Matrix.of fun b c : Fin K =>
      (if b = c then rr n l θ φ b else 0) + gg n l θ φ * rr n l θ φ b * rr n l θ φ c := by
    unfold SSModel.N
    rw [hA]
    apply Matrix.inv_eq_right_inv
    ext b c
    rw [Matrix.mul_apply, Matrix.one_apply]
    simp only [Matrix.of_apply]
    have hterm : ∀ j, ((if b = j then 1 / (1 - φ) + n b * tt l θ b else 0) - yK K φ) *
        ((if j = c then rr n l θ φ j else 0) + gg n l θ φ * rr n l θ φ j * rr n l θ φ c) =
        (if b = j then (1 / (1 - φ) + n b * tt l θ b) * ((if j = c then rr n l θ φ j else 0) +
          gg n l θ φ * rr n l θ φ j * rr n l θ φ c) else 0)
        - (if j = c then yK K φ * rr n l θ φ j else 0)
        - yK K φ * gg n l θ φ * rr n l θ φ c * rr n l θ φ j := by
      intro j; split_ifs <;> ring
    rw [sum_congr rfl fun j _ => hterm j, sum_sub_distrib, sum_sub_distrib, sum_ite_eq,
      sum_ite_eq', ← mul_sum]
    simp only [mem_univ, ite_true]
    have hr := (rr_facts n hl hθ h1 b).2.2.2
    by_cases hbc : b = c
    · subst hbc
      simp only [ite_true]
      linear_combination (1 + gg n l θ φ * rr n l θ φ b) * hr + rr n l θ φ b * hg
    · simp only [hbc, ite_false]
      linear_combination (gg n l θ φ * rr n l θ φ c) * hr + rr n l θ φ c * hg
  rw [hinv]; rfl

/-- Item constant `q_b = √((1 + t_b)/t_b)`. -/
noncomputable def qq (l θ : Fin K → ℝ) (b : Fin K) : ℝ := Real.sqrt ((1 + tt l θ b) / tt l θ b)

include hl hθ h0 h1 in
/-- Posterior variance bound: `N_bb (1 + n_b t_b) ≤ 1`. -/
lemma N_diag_le (hK : 1 ≤ K) (b : Fin K) :
    (rr n l θ φ b + gg n l θ φ * rr n l θ φ b ^ 2) * (1 + n b * tt l θ b) ≤ 1 := by
  obtain ⟨hr, hr1, -, hrS⟩ := rr_facts n hl hθ h1 b
  obtain ⟨he, heq, hb⟩ := e_facts h0 h1 hK
  obtain ⟨-, -, hg⟩ := gg_facts n hl hθ h0 h1 hK
  have ha : 0 < 1 - φ := by linarith
  have hden := lt_of_lt_of_le (by positivity) (den_ge n hl hθ h0 h1 hK)
  set r := rr n l θ φ b with hrdef
  set g := gg n l θ φ
  set e := yK K φ
  set c := φ / (1 - φ) with hc
  have hc0 : 0 ≤ c := by positivity
  have hc1 : 1 / (1 - φ) = 1 + c := by rw [hc]; field_simp; ring
  -- the other `r`s sum to at most `(K - 1)(1 - φ)`
  have hR : ∑ x, rr n l θ φ x ≤ r + (K - 1) * (1 - φ) := by
    rw [← add_sum_erase univ (rr n l θ φ) (mem_univ b)]
    have h2 : ∑ x ∈ univ.erase b, rr n l θ φ x ≤ ∑ _x ∈ univ.erase b, (1 - φ) :=
      sum_le_sum fun x _ => (rr_facts n hl hθ h1 x).2.1
    rw [sum_const, card_erase_of_mem (mem_univ b), card_univ, Fintype.card_fin, nsmul_eq_mul,
      Nat.cast_sub hK, Nat.cast_one] at h2
    linarith
  -- `e (1 + (K - 1) φ) = c`
  have hec : e * (1 + (K - 1) * φ) = c := by
    rw [hc, eq_div_iff ha.ne']; linear_combination heq
  -- `g (1 - c r) ≤ c`
  have hkey : g * (1 - c * r) ≤ c := by
    have h3 : e * (1 - c * r) ≤ c * (1 - e * ∑ x, rr n l θ φ x) := by
      have h4 : c * (e * ∑ x, rr n l θ φ x) ≤ c * (e * (r + (K - 1) * (1 - φ))) :=
        mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hR he) hc0
      have h5 : c * (1 - φ) = φ := by rw [hc]; exact div_mul_cancel₀ _ ha.ne'
      have h6 : c * (e * (r + (K - 1) * (1 - φ))) = c * e * r + (c - e) := by
        linear_combination (e * ((K : ℝ) - 1)) * h5 + hec
      linarith
    have h7 : g * (1 - c * r) * (1 - e * ∑ x, rr n l θ φ x) ≤
        c * (1 - e * ∑ x, rr n l θ φ x) := by
      calc g * (1 - c * r) * (1 - e * ∑ x, rr n l θ φ x)
          = (g * (1 - e * ∑ x, rr n l θ φ x)) * (1 - c * r) := by ring
        _ = e * (1 - c * r) := by rw [hg]
        _ ≤ _ := h3
    exact le_of_mul_le_mul_right h7 hden
  have hS : r * (1 + n b * tt l θ b) = 1 - c * r := by
    rw [hc1] at hrS; linear_combination hrS
  have : (r + g * r ^ 2) * (1 + n b * tt l θ b) = (1 + g * r) * (1 - c * r) := by
    linear_combination (1 + g * r) * hS
  rw [this]
  nlinarith [mul_le_mul_of_nonneg_left hkey hr.le]

/-- Node factors: `t ≤ w²` and `w ≤ t q`. -/
lemma wB_bounds (hK : 1 ≤ K) {b : Fin K} (hb : 1 ≤ n b) :
    tt l θ b ≤ wB n hl hθ (PhiK_pd (K := K) h0 h1) b ^ 2 ∧
      wB n hl hθ (PhiK_pd (K := K) h0 h1) b ≤ tt l θ b * qq l θ b := by
  have ht := tt_pos hl hθ b
  obtain ⟨hr, -, -, -⟩ := rr_facts n hl hθ h1 b
  obtain ⟨heg, -, -⟩ := gg_facts n hl hθ h0 h1 hK
  have hg0 : 0 ≤ gg n l θ φ := (e_facts h0 h1 hK).1.trans heg
  have hNle := N_diag_le n hl hθ h0 h1 hK b
  have hNe : (mdl n hl hθ (PhiK_pd (K := K) h0 h1)).N b b =
      rr n l θ φ b + gg n l θ φ * rr n l θ φ b ^ 2 := by
    rw [N_formula n hl hθ h0 h1 hK, if_pos rfl]; ring
  have hN0 : 0 ≤ rr n l θ φ b + gg n l θ φ * rr n l θ φ b ^ 2 := by positivity
  have hgap : 0 < 1 - (mdl n hl hθ (PhiK_pd (K := K) h0 h1)).N b b * tt l θ b :=
    (mdl n hl hθ (PhiK_pd (K := K) h0 h1)).gap_pos ⟨b, ⟨0, hb⟩⟩
  have hsq : wB n hl hθ (PhiK_pd (K := K) h0 h1) b ^ 2 =
      tt l θ b / (1 - (mdl n hl hθ (PhiK_pd (K := K) h0 h1)).N b b * tt l θ b) := by
    unfold wB; exact Real.sq_sqrt (by positivity)
  rw [hNe] at hsq hgap
  set N := rr n l θ φ b + gg n l θ φ * rr n l θ φ b ^ 2
  have hb' : (1 : ℝ) ≤ n b := by exact_mod_cast hb
  have hNt : N * (1 + tt l θ b) ≤ 1 :=
    (mul_le_mul_of_nonneg_left (by nlinarith) hN0).trans hNle
  constructor
  · rw [hsq, le_div_iff₀ hgap]
    nlinarith [mul_nonneg hN0 ht.le]
  · have hq0 : 0 ≤ qq l θ b := Real.sqrt_nonneg _
    have hw0 : 0 ≤ wB n hl hθ (PhiK_pd (K := K) h0 h1) b := Real.sqrt_nonneg _
    rw [← sq_le_sq₀ hw0 (by positivity), hsq, mul_pow, qq, Real.sq_sqrt (by positivity),
      div_le_iff₀ hgap]
    have e : tt l θ b ^ 2 * ((1 + tt l θ b) / tt l θ b) = tt l θ b * (1 + tt l θ b) := by
      field_simp
    rw [e]
    nlinarith [mul_le_mul_of_nonneg_left hNt (mul_nonneg ht.le ht.le)]

/-- One factor's contribution to a degree is bounded, however long the factor is. -/
lemma term_bound (hK : 1 ≤ K) (hn : ∀ b, 1 ≤ n b) (b c : Fin K) :
    (n c : ℝ) * kap n hl hθ (PhiK_pd (K := K) h0 h1) b c ≤
      wB n hl hθ (PhiK_pd (K := K) h0 h1) b * (qq l θ c / (1 - φ)) := by
  have ha : 0 < 1 - φ := by linarith
  have ht := tt_pos hl hθ c
  obtain ⟨heg, hgφ, -⟩ := gg_facts n hl hθ h0 h1 hK
  have hg0 : 0 ≤ gg n l θ φ := (e_facts h0 h1 hK).1.trans heg
  obtain ⟨hrb, hrb1, -, -⟩ := rr_facts n hl hθ h1 b
  obtain ⟨hrc, -, hrcS, -⟩ := rr_facts n hl hθ h1 c
  have hq0 : 0 ≤ qq l θ c := Real.sqrt_nonneg _
  have hwb := (wB_pos n hl hθ (PhiK_pd (K := K) h0 h1) (hn b)).le
  have hwc := (wB_bounds n hl hθ h0 h1 hK (hn c)).2
  have hnc : (0 : ℝ) ≤ n c := Nat.cast_nonneg _
  have hq1 : qq l θ c ≤ qq l θ c / (1 - φ) := by
    rw [le_div_iff₀ ha]; nlinarith
  unfold kap
  rw [N_formula n hl hθ h0 h1 hK]
  by_cases hbc : b = c
  · subst hbc
    have hNle := N_diag_le n hl hθ h0 h1 hK b
    have hN0 : 0 ≤ rr n l θ φ b + gg n l θ φ * rr n l θ φ b ^ 2 := by positivity
    rw [if_pos rfl, show rr n l θ φ b + gg n l θ φ * rr n l θ φ b * rr n l θ φ b =
      rr n l θ φ b + gg n l θ φ * rr n l θ φ b ^ 2 by ring, abs_of_nonneg hN0]
    set N := rr n l θ φ b + gg n l θ φ * rr n l θ φ b ^ 2
    set w := wB n hl hθ (PhiK_pd (K := K) h0 h1) b
    have h2 : (n b : ℝ) * N * w ≤ qq l θ b := by
      calc (n b : ℝ) * N * w ≤ n b * N * (tt l θ b * qq l θ b) :=
            mul_le_mul_of_nonneg_left hwc (by positivity)
        _ = (N * (n b * tt l θ b)) * qq l θ b := by ring
        _ ≤ 1 * qq l θ b := mul_le_mul_of_nonneg_right (by nlinarith) hq0
        _ = qq l θ b := one_mul _
    calc (n b : ℝ) * (N * w * w) = w * (n b * N * w) := by ring
      _ ≤ w * (qq l θ b / (1 - φ)) := mul_le_mul_of_nonneg_left (h2.trans hq1) hwb
  · rw [if_neg hbc, zero_add, abs_of_nonneg (by positivity)]
    set w := wB n hl hθ (PhiK_pd (K := K) h0 h1) b
    set w' := wB n hl hθ (PhiK_pd (K := K) h0 h1) c
    have h2 : (n c : ℝ) * rr n l θ φ c * w' ≤ qq l θ c := by
      calc (n c : ℝ) * rr n l θ φ c * w' ≤ n c * rr n l θ φ c * (tt l θ c * qq l θ c) :=
            mul_le_mul_of_nonneg_left hwc (by positivity)
        _ = (n c * tt l θ c * rr n l θ φ c) * qq l θ c := by ring
        _ ≤ 1 * qq l θ c := mul_le_mul_of_nonneg_right hrcS hq0
        _ = qq l θ c := one_mul _
    have h3 : gg n l θ φ * rr n l θ φ b ≤ 1 / (1 - φ) := by
      rw [le_div_iff₀ ha]
      have := mul_le_mul_of_nonneg_left hrb1 (mul_nonneg hg0 ha.le)
      nlinarith
    calc (n c : ℝ) * (gg n l θ φ * rr n l θ φ b * rr n l θ φ c * w * w')
        = w * ((gg n l θ φ * rr n l θ φ b) * (n c * rr n l θ φ c * w')) := by ring
      _ ≤ w * (1 / (1 - φ) * qq l θ c) := by
          refine mul_le_mul_of_nonneg_left (mul_le_mul h3 h2 ?_ (by positivity)) hwb
          exact mul_nonneg (by positivity) (Real.sqrt_nonneg _)
      _ = w * (qq l θ c / (1 - φ)) := by ring

/-- Every degree is bounded by a constant that does not depend on the scale lengths. -/
lemma dF_le (hK : 1 ≤ K) (hn : ∀ b, 1 ≤ n b) (b : Fin K) :
    dF n hl hθ (PhiK_pd (K := K) h0 h1) b ≤
      wB n hl hθ (PhiK_pd (K := K) h0 h1) b * ((∑ c, qq l θ c) / (1 - φ)) := by
  unfold dF dg
  simp only [sz_fst]
  have h2 := sum_le_sum fun c (_ : c ∈ univ) => term_bound n hl hθ h0 h1 hK hn b c
  rw [← mul_sum, ← sum_div] at h2
  linarith [kap_nonneg n hl hθ (PhiK_pd (K := K) h0 h1) b b]

/-- The total weight grows with every factor's length. -/
lemma vF_ge' (hK : 1 ≤ K) (hn : ∀ b, 1 ≤ n b) (m : Fin K) :
    ((n m : ℝ) - 1) * (n m * tt l θ m * rr n l θ φ m) ≤
      vF n hl hθ (PhiK_pd (K := K) h0 h1) := by
  refine le_trans ?_ (vF_ge n hl hθ (PhiK_pd (K := K) h0 h1) hn m)
  obtain ⟨heg, -, -⟩ := gg_facts n hl hθ h0 h1 hK
  have hg0 : 0 ≤ gg n l θ φ := (e_facts h0 h1 hK).1.trans heg
  obtain ⟨hr, -, -, -⟩ := rr_facts n hl hθ h1 m
  have hw := (wB_bounds n hl hθ h0 h1 hK (hn m)).1
  have ht := tt_pos hl hθ m
  have hm : (1 : ℝ) ≤ n m := by exact_mod_cast hn m
  have hN0 : rr n l θ φ m ≤ rr n l θ φ m + gg n l θ φ * rr n l θ φ m * rr n l θ φ m := by
    have : 0 ≤ gg n l θ φ * rr n l θ φ m * rr n l θ φ m := by positivity
    linarith
  have hkap : rr n l θ φ m * tt l θ m ≤ kap n hl hθ (PhiK_pd (K := K) h0 h1) m m := by
    unfold kap
    rw [N_formula n hl hθ h0 h1 hK, if_pos rfl, abs_of_nonneg (hr.le.trans hN0), mul_assoc, ← sq]
    exact mul_le_mul hN0 hw ht.le (hr.le.trans hN0)
  calc ((n m : ℝ) - 1) * (n m * tt l θ m * rr n l θ φ m)
      = (n m * ((n m : ℝ) - 1)) * (rr n l θ φ m * tt l θ m) := by ring
    _ ≤ (n m * ((n m : ℝ) - 1)) * kap n hl hθ (PhiK_pd (K := K) h0 h1) m m :=
        mul_le_mul_of_nonneg_left hkap (mul_nonneg (by linarith) (by linarith))
    _ = _ := by ring

/-- **Theorem (a long scale breaks the others), explicit form.** `K ≥ 3` factors with common
correlation `0 ≤ φ < 1`. If factor `m` is long enough for the displayed inequality, then merging
two *other* factors `k` and `c` scores strictly higher than the true partition. -/
theorem long_scale_breaks (hK : 1 ≤ K) (hn : ∀ b, 1 ≤ n b) {k c : Fin K} (hkc : k ≠ c) (m : Fin K)
    (hlong : ((∑ b, qq l θ b) / (1 - φ)) ^ 2 < yK K φ * rr n l θ φ k * rr n l θ φ c *
      (((n m : ℝ) - 1) * (n m * tt l θ m * rr n l θ φ m))) :
    modQ (net n hl hθ (PhiK_pd (K := K) h0 h1)) Sigma.fst <
      modQ (net n hl hθ (PhiK_pd (K := K) h0 h1)) (merge Sigma.fst k c) := by
  have hv := vF_ge' n hl hθ h0 h1 hK hn m
  obtain ⟨hrk, -, -, -⟩ := rr_facts n hl hθ h1 k
  obtain ⟨hrc, -, -, -⟩ := rr_facts n hl hθ h1 c
  obtain ⟨heg, -, -⟩ := gg_facts n hl hθ h0 h1 hK
  have he := (e_facts h0 h1 hK).1
  have hg0 : 0 ≤ gg n l θ φ := he.trans heg
  have hwk := wB_pos n hl hθ (PhiK_pd (K := K) h0 h1) (hn k)
  have hwc := wB_pos n hl hθ (PhiK_pd (K := K) h0 h1) (hn c)
  have hdk := dF_le n hl hθ h0 h1 hK hn k
  have hdc := dF_le n hl hθ h0 h1 hK hn c
  have hdc0 := dF_nonneg n hl hθ (PhiK_pd (K := K) h0 h1) (hn c)
  set G := (∑ b, qq l θ b) / (1 - φ)
  set X := ((n m : ℝ) - 1) * (n m * tt l θ m * rr n l θ φ m)
  have hG0 : 0 ≤ G := div_nonneg (sum_nonneg fun b _ => Real.sqrt_nonneg _) (by linarith)
  have hC0 : 0 ≤ yK K φ * rr n l θ φ k * rr n l θ φ c := by positivity
  have hX : 0 < X := by
    by_contra h
    have := mul_nonpos_of_nonneg_of_nonpos hC0 (not_lt.1 h)
    nlinarith [sq_nonneg G]
  have hvpos : 0 < vF n hl hθ (PhiK_pd (K := K) h0 h1) := lt_of_lt_of_le hX hv
  have hkap : yK K φ * rr n l θ φ k * rr n l θ φ c *
      (wB n hl hθ (PhiK_pd (K := K) h0 h1) k * wB n hl hθ (PhiK_pd (K := K) h0 h1) c) ≤
      kap n hl hθ (PhiK_pd (K := K) h0 h1) k c := by
    unfold kap
    rw [N_formula n hl hθ h0 h1 hK, if_neg hkc, zero_add, abs_of_nonneg (by positivity), mul_assoc
      (gg n l θ φ * rr n l θ φ k * rr n l θ φ c)]
    exact mul_le_mul_of_nonneg_right (mul_le_mul_of_nonneg_right
      (mul_le_mul_of_nonneg_right heg hrk.le) hrc.le) (by positivity)
  rw [net_eq]
  refine merge_wins (kap_symm n hl hθ _) (fun b => by rw [sz_fst]; exact hn b) hvpos hkc ?_
  set wk := wB n hl hθ (PhiK_pd (K := K) h0 h1) k
  set wc := wB n hl hθ (PhiK_pd (K := K) h0 h1) c
  calc dF n hl hθ (PhiK_pd (K := K) h0 h1) k * dF n hl hθ (PhiK_pd (K := K) h0 h1) c
      ≤ (wk * G) * (wc * G) := mul_le_mul hdk hdc hdc0 (by positivity)
    _ = (wk * wc) * G ^ 2 := by ring
    _ < (wk * wc) * (yK K φ * rr n l θ φ k * rr n l θ φ c * X) :=
        mul_lt_mul_of_pos_left hlong (by positivity)
    _ = (yK K φ * rr n l θ φ k * rr n l θ φ c * (wk * wc)) * X := by ring
    _ ≤ kap n hl hθ (PhiK_pd (K := K) h0 h1) k c * vF n hl hθ (PhiK_pd (K := K) h0 h1) :=
        mul_le_mul hkap hv hX.le (kap_nonneg n hl hθ _ k c)

/-- **Theorem (eventual failure).** Fix `K` factors with common correlation `0 < φ < 1`, their
item qualities, and all lengths except that of factor `m`. Once factor `m` is long enough, merging
any two *other* factors `k` and `c` beats the true partition, even with infinite data. -/
theorem eventually_breaks (hK : 1 ≤ K) (hφ : 0 < φ) (hn : ∀ b, 1 ≤ n b) {k c m : Fin K}
    (hkc : k ≠ c) (hkm : k ≠ m) (hcm : c ≠ m) :
    ∃ N₀ : ℕ, ∀ N ≥ N₀,
      modQ (net (Function.update n m N) hl hθ (PhiK_pd (K := K) hφ.le h1)) Sigma.fst <
        modQ (net (Function.update n m N) hl hθ (PhiK_pd (K := K) hφ.le h1))
          (merge Sigma.fst k c) := by
  have ha : 0 < 1 - φ := by linarith
  have ht := tt_pos hl hθ m
  have hepos : 0 < yK K φ := by
    have := (e_facts hφ.le h1 hK).2.2
    unfold yK; positivity
  obtain ⟨hrk, -, -, -⟩ := rr_facts n hl hθ h1 k
  obtain ⟨hrc, -, -, -⟩ := rr_facts n hl hθ h1 c
  set G := (∑ b, qq l θ b) / (1 - φ)
  -- for `N ≥ 1`, `N t r ≥ δ := t / (1/(1 - φ) + t)`
  set δ := tt l θ m / (1 / (1 - φ) + tt l θ m) with hδ
  have hδ0 : 0 < δ := by positivity
  set A := yK K φ * rr n l θ φ k * rr n l θ φ c * δ with hA
  have hA0 : 0 < A := by positivity
  obtain ⟨N₀, hN₀⟩ := exists_nat_gt (G ^ 2 / A + 1)
  refine ⟨N₀ + 1, fun N hN => ?_⟩
  have hN1 : 1 ≤ N := by omega
  have hN1' : (1 : ℝ) ≤ N := by exact_mod_cast hN1
  have hNN : G ^ 2 / A + 1 < N := hN₀.trans (by exact_mod_cast (by omega : N₀ < N))
  have hn' : ∀ b, 1 ≤ Function.update n m N b := by
    intro b
    by_cases hb : b = m
    · subst hb; simpa using hN1
    · rw [Function.update_of_ne hb]; exact hn b
  refine long_scale_breaks _ hl hθ hφ.le h1 hK hn' hkc m ?_
  have ek : rr (Function.update n m N) l θ φ k = rr n l θ φ k := by
    unfold rr; rw [Function.update_of_ne hkm]
  have ec : rr (Function.update n m N) l θ φ c = rr n l θ φ c := by
    unfold rr; rw [Function.update_of_ne hcm]
  rw [ek, ec, Function.update_self]
  have hδle : δ ≤ N * tt l θ m * rr (Function.update n m N) l θ φ m := by
    unfold rr
    rw [Function.update_self, hδ, mul_one_div, div_le_div_iff₀ (by positivity) (by positivity)]
    have : 0 < 1 / (1 - φ) := by positivity
    nlinarith [mul_pos this ht]
  have h3 : G ^ 2 < (N - 1) * A := by
    have : G ^ 2 / A < N - 1 := by linarith
    rwa [div_lt_iff₀ hA0] at this
  calc G ^ 2 < (N - 1) * A := h3
    _ = yK K φ * rr n l θ φ k * rr n l θ φ c * ((N - 1) * δ) := by rw [hA]; ring
    _ ≤ _ := mul_le_mul_of_nonneg_left (mul_le_mul_of_nonneg_left hδle (by linarith))
        (by positivity)

/-- In particular the true partition is then not the modularity optimum. -/
theorem eventually_not_recovered (hK : 1 ≤ K) (hφ : 0 < φ) (hn : ∀ b, 1 ≤ n b) {k c m : Fin K}
    (hkc : k ≠ c) (hkm : k ≠ m) (hcm : c ≠ m) :
    ∃ N₀ : ℕ, ∀ N ≥ N₀,
      ¬ Recovered (net (Function.update n m N) hl hθ (PhiK_pd (K := K) hφ.le h1)) Sigma.fst := by
  obtain ⟨N₀, h⟩ := eventually_breaks n hl hθ h1 hK hφ hn hkc hkm hcm
  refine ⟨max N₀ 1, fun N hN hrec => ?_⟩
  have hlt := h N (le_of_max_le_left hN)
  have hn' : ∀ b, 1 ≤ Function.update n m N b := by
    intro b
    by_cases hb : b = m
    · subst hb; simpa using le_of_max_le_right hN
    · rw [Function.update_of_ne hb]; exact hn b
  refine lt_asymm hlt (hrec (Fin K) (merge Sigma.fst k c)
    ⟨⟨k, ⟨0, hn' k⟩⟩, ⟨c, ⟨0, hn' c⟩⟩, ?_⟩)
  simp [merge, hkc]

end Long

end EGAM

#print axioms EGAM.within_of_between
#print axioms EGAM.planted_iff
#print axioms EGAM.singleton_never
#print axioms EGAM.ega_iff
#print axioms EGAM.long_scale_breaks
#print axioms EGAM.eventually_breaks
#print axioms EGAM.eventually_not_recovered
