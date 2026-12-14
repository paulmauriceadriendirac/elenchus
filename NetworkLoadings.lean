import FactorNetworks
import NetworkCentrality

/-!
# Network loadings are bounded by `1/√n`

Christensen and Golino's network loadings ("BRM" loadings, the default of `EGAnet::net.loads`)
are defined from a partial-correlation network and a community `C`: the unstandardized loading of
item `i` is its within-community strength `sᵢ = ∑_{j ∈ C, j ≠ i} |ρᵢⱼ|`, and the standardized
loading divides it by `√D`, where `D` is the sum of the unstandardized loadings (EGAnet's `D` also
adds the cross-community strengths into `C`, which only makes `D` larger).

* `sum_pc_lt`: in **any** Gaussian graphical model, the partial correlations inside any set `C`
  of nodes sum (over ordered pairs) to less than `|C|`. One line from positive definiteness.
* `mean_brm_lt`: hence, whenever the edges inside `C` are nonnegative, the mean network loading
  of `C` is below `1/√|C|`, for any denominator `D` at least the within-community total.
  `mean_brm_lt_thresholds`: with 9, 17 or 45 items, the mean is below `.35`, `.25` or `.15`,
  the cut-offs proposed for large, moderate and small network loadings.
* `SSModel.mean_brm_lt`: this applies to every cluster of every simple-structure factor model.
* `brm_parallel`, `brm_parallel_lt` (one factor, `p` parallel items with `t = λ²/θ`): every
  network loading equals `√((p − 1)/p · t/(1 + (p − 1)t))`, which is below `1/√p` for every
  loading.
-/

open Finset Matrix
open scoped Matrix

set_option linter.unusedSectionVars false
set_option linter.unusedSimpArgs false
set_option linter.deprecated false

namespace NetworkLoadings

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-- Partial correlation computed from a precision matrix. -/
noncomputable def pc (K : Matrix ι ι ℝ) (i j : ι) : ℝ := -K i j / Real.sqrt (K i i * K j j)

/-- **Theorem.** In any Gaussian graphical model, the partial correlations among the nodes of any
nonempty set `C` sum, over ordered pairs, to less than `|C|`. -/
theorem sum_pc_lt (K : Matrix ι ι ℝ) (hK : K.PosDef) (C : Finset ι) (hC : C.Nonempty) :
    ∑ i ∈ C, ∑ j ∈ C.erase i, pc K i j < C.card := by
  have hd : ∀ i, 0 < K i i := fun i => hK.diag_pos
  have hs : ∀ i, 0 < Real.sqrt (K i i) := fun i => Real.sqrt_pos.2 (hd i)
  set x : ι → ℝ := fun i => if i ∈ C then 1 / Real.sqrt (K i i) else 0 with hx
  have hx0 : x ≠ 0 := by
    obtain ⟨i, hi⟩ := hC
    intro h
    have h1 := congrFun h i
    simp only [hx, hi, ite_true, Pi.zero_apply] at h1
    have := hs i
    field_simp at h1
    norm_num at h1
  have hpos := (Matrix.posDef_iff_dotProduct_mulVec.1 hK).2 hx0
  have hq : star x ⬝ᵥ (K *ᵥ x)
      = ∑ i ∈ C, ∑ j ∈ C, K i j / (Real.sqrt (K i i) * Real.sqrt (K j j)) := by
    simp only [dotProduct, mulVec, star_trivial, Finset.mul_sum]
    rw [← Finset.sum_subset (Finset.subset_univ C) (fun i _ hi => ?_)]
    · refine Finset.sum_congr rfl fun i hi => ?_
      rw [← Finset.sum_subset (Finset.subset_univ C) (fun j _ hj => ?_)]
      · refine Finset.sum_congr rfl fun j hj => ?_
        simp only [hx, hi, hj, ite_true]
        have := hs i; have := hs j
        field_simp
      · simp only [hx, hj, ite_false, mul_zero]
    · refine Finset.sum_eq_zero fun j _ => ?_
      simp only [hx, hi, ite_false, zero_mul]
  have hsplit : ∑ i ∈ C, ∑ j ∈ C, K i j / (Real.sqrt (K i i) * Real.sqrt (K j j))
      = C.card - ∑ i ∈ C, ∑ j ∈ C.erase i, pc K i j := by
    have hdiag : ∀ i, K i i / (Real.sqrt (K i i) * Real.sqrt (K i i)) = 1 := fun i => by
      rw [Real.mul_self_sqrt (hd i).le, div_self (hd i).ne']
    have hoff : ∀ i j, K i j / (Real.sqrt (K i i) * Real.sqrt (K j j)) = -pc K i j := fun i j => by
      unfold pc
      rw [Real.sqrt_mul (hd i).le, neg_div, neg_neg]
    rw [card_eq_sum_ones, Nat.cast_sum, ← sum_sub_distrib]
    refine sum_congr rfl fun i hi => ?_
    rw [← add_sum_erase C _ hi, hdiag]
    simp only [hoff, sum_neg_distrib, Nat.cast_one]
    ring
  rw [hq, hsplit] at hpos
  linarith

/-- Within-community strength: the unstandardized network loading of item `i` on community
`C`. -/
noncomputable def raw (ρ : ι → ι → ℝ) (C : Finset ι) (i : ι) : ℝ := ∑ j ∈ C.erase i, |ρ i j|

/-- Standardized network loading with denominator `D` (Christensen and Golino use the sum of the
unstandardized loadings on the community). -/
noncomputable def brm (ρ : ι → ι → ℝ) (C : Finset ι) (D : ℝ) (i : ι) : ℝ :=
  raw ρ C i / Real.sqrt D

/-- **Theorem.** If the partial correlations inside a community `C` are nonnegative, the network
loadings of its items sum to less than `√|C|`, for any denominator `D` that is at least the total
within-community strength. -/
theorem sum_brm_lt (K : Matrix ι ι ℝ) (hK : K.PosDef) (C : Finset ι) (hC : C.Nonempty)
    (hnn : ∀ i ∈ C, ∀ j ∈ C, i ≠ j → 0 ≤ pc K i j) {D : ℝ}
    (hD : ∑ k ∈ C, raw (pc K) C k ≤ D) :
    ∑ i ∈ C, brm (pc K) C D i < Real.sqrt C.card := by
  set T := ∑ k ∈ C, raw (pc K) C k with hT
  have hTeq : T = ∑ i ∈ C, ∑ j ∈ C.erase i, pc K i j := by
    rw [hT]
    refine sum_congr rfl fun i hi => sum_congr rfl fun j hj => ?_
    exact abs_of_nonneg (hnn i hi j (mem_of_mem_erase hj) (ne_of_mem_erase hj).symm)
  have hTlt : T < C.card := hTeq ▸ sum_pc_lt K hK C hC
  have hT0 : 0 ≤ T := sum_nonneg fun k _ => sum_nonneg fun j _ => abs_nonneg _
  have hcard : (0 : ℝ) < C.card := by exact_mod_cast hC.card_pos
  have hsum : ∑ i ∈ C, brm (pc K) C D i = T / Real.sqrt D := by
    unfold brm; rw [← sum_div]
  rw [hsum]
  rcases hT0.eq_or_lt with h0 | hpos
  · rw [← h0, zero_div]; exact Real.sqrt_pos.2 hcard
  · have hDpos : 0 < D := lt_of_lt_of_le hpos hD
    have h1 : T / Real.sqrt D ≤ T / Real.sqrt T :=
      div_le_div_of_nonneg_left hT0 (Real.sqrt_pos.2 hpos) (Real.sqrt_le_sqrt hD)
    have h2 : T / Real.sqrt T = Real.sqrt T := by
      rw [div_eq_iff (Real.sqrt_pos.2 hpos).ne', Real.mul_self_sqrt hT0]
    have h3 : Real.sqrt T < Real.sqrt C.card := Real.sqrt_lt_sqrt hT0 hTlt
    linarith

/-- **Corollary.** The *mean* network loading of a community of `n` items with nonnegative
internal edges is below `1/√n`. -/
theorem mean_brm_lt (K : Matrix ι ι ℝ) (hK : K.PosDef) (C : Finset ι) (hC : C.Nonempty)
    (hnn : ∀ i ∈ C, ∀ j ∈ C, i ≠ j → 0 ≤ pc K i j) {D : ℝ}
    (hD : ∑ k ∈ C, raw (pc K) C k ≤ D) :
    (∑ i ∈ C, brm (pc K) C D i) / C.card < 1 / Real.sqrt C.card := by
  have hcard : (0 : ℝ) < C.card := by exact_mod_cast hC.card_pos
  have hs := Real.sqrt_pos.2 hcard
  have h := sum_brm_lt K hK C hC hnn hD
  rw [div_lt_div_iff₀ hcard hs]
  calc (∑ i ∈ C, brm (pc K) C D i) * Real.sqrt C.card
      < Real.sqrt C.card * Real.sqrt C.card := mul_lt_mul_of_pos_right h hs
    _ = 1 * C.card := by rw [Real.mul_self_sqrt hcard.le, one_mul]

/-- **Corollary (the proposed cut-offs).** With at least 9, 17 or 45 items, the mean network
loading of a community with nonnegative internal edges is below `.35`, `.25` or `.15`. -/
theorem mean_brm_lt_thresholds (K : Matrix ι ι ℝ) (hK : K.PosDef) (C : Finset ι)
    (hnn : ∀ i ∈ C, ∀ j ∈ C, i ≠ j → 0 ≤ pc K i j) {D : ℝ}
    (hD : ∑ k ∈ C, raw (pc K) C k ≤ D) :
    (9 ≤ C.card → (∑ i ∈ C, brm (pc K) C D i) / C.card < 35 / 100) ∧
    (17 ≤ C.card → (∑ i ∈ C, brm (pc K) C D i) / C.card < 25 / 100) ∧
    (45 ≤ C.card → (∑ i ∈ C, brm (pc K) C D i) / C.card < 15 / 100) := by
  have key : ∀ n : ℕ, ∀ q : ℝ, 0 < q → 1 < q ^ 2 * n → C.card = n →
      (∑ i ∈ C, brm (pc K) C D i) / C.card < q := by
    intro n q hq hn hcn
    have hC : C.Nonempty := by
      rw [← card_pos, hcn]
      by_contra h0
      have : n = 0 := by omega
      rw [this] at hn; simp at hn; linarith
    have h := mean_brm_lt K hK C hC hnn hD
    have hcard : (0 : ℝ) < C.card := by exact_mod_cast hC.card_pos
    have hs := Real.sqrt_pos.2 hcard
    have hlt : 1 / Real.sqrt C.card < q := by
      rw [div_lt_iff₀ hs]
      have : 1 < q * Real.sqrt C.card := by
        have h2 : (q * Real.sqrt C.card) ^ 2 = q ^ 2 * C.card := by
          rw [mul_pow, Real.sq_sqrt hcard.le]
        rw [hcn] at h2 ⊢
        have hqs : 0 ≤ q * Real.sqrt n := mul_nonneg hq.le (Real.sqrt_nonneg _)
        nlinarith [h2, hqs]
      linarith
    linarith
  refine ⟨fun h => key C.card _ (by norm_num) ?_ rfl, fun h => key C.card _ (by norm_num) ?_ rfl,
    fun h => key C.card _ (by norm_num) ?_ rfl⟩
  · have : (9 : ℝ) ≤ C.card := by exact_mod_cast h
    nlinarith
  · have : (17 : ℝ) ≤ C.card := by exact_mod_cast h
    nlinarith
  · have : (45 : ℝ) ≤ C.card := by exact_mod_cast h
    nlinarith

end NetworkLoadings

/-! ## Factor models -/

namespace FactorNetworks.SSModel

open NetworkLoadings

variable {ι β : Type*} [Fintype ι] [DecidableEq ι] [Fintype β] [DecidableEq β] (F : SSModel ι β)

lemma pcor_eq_pc : F.pcor = pc F.Sigma⁻¹ := rfl

/-- Within a cluster, every partial correlation is positive. -/
lemma pcor_within_pos {i j : ι} (hij : i ≠ j) (h : F.blk i = F.blk j) : 0 < F.pcor i j := by
  rw [F.pcor_eq hij, h]
  exact mul_pos (mul_pos F.N_pd.diag_pos (F.w_pos i)) (F.w_pos j)

/-- **Theorem.** In every simple-structure factor model, the mean network loading of each cluster
of `n` items is below `1/√n`. -/
theorem mean_brm_lt (b : β) (hC : (univ.filter fun i => F.blk i = b).Nonempty) {D : ℝ}
    (hD : ∑ k ∈ univ.filter (fun i => F.blk i = b),
      raw F.pcor (univ.filter fun i => F.blk i = b) k ≤ D) :
    (∑ i ∈ univ.filter (fun i => F.blk i = b), brm F.pcor (univ.filter fun i => F.blk i = b) D i)
        / (univ.filter fun i => F.blk i = b).card
      < 1 / Real.sqrt (univ.filter fun i => F.blk i = b).card := by
  rw [F.pcor_eq_pc] at hD ⊢
  refine NetworkLoadings.mean_brm_lt F.Sigma⁻¹ F.Sigma_pd.inv _ hC (fun i hi j hj hij => ?_) hD
  rw [← F.pcor_eq_pc]
  simp only [mem_filter] at hi hj
  exact (F.pcor_within_pos hij (hi.2.trans hj.2.symm)).le

end FactorNetworks.SSModel

/-! ## One factor, parallel items: the exact loading -/

namespace OneFactorNetwork.Model

open NetworkLoadings

variable {ι : Type*} [Fintype ι] [DecidableEq ι] (F : Model ι)

/-- **Theorem (parallel items).** If every item has the same signal-to-noise ratio `t = λ²/θ`,
every network loading (one community: all `p` items) equals
`√((p − 1)/p · t/(1 + (p − 1)t))`. -/
theorem brm_parallel {t : ℝ} (ht : ∀ i, F.t i = t) (hp : 2 ≤ Fintype.card ι) (i : ι) :
    brm F.pcor univ (∑ k, raw F.pcor univ k) i
      = Real.sqrt (((Fintype.card ι : ℝ) - 1) / (Fintype.card ι : ℝ) *
          (t / (1 + ((Fintype.card ι : ℝ) - 1) * t))) := by
  set p : ℝ := (Fintype.card ι : ℝ) with hpdef
  have hp' : (2 : ℝ) ≤ p := by rw [hpdef]; exact_mod_cast hp
  have ht0 : 0 < t := ht i ▸ F.t_pos i
  have hS : F.S = p * t := by
    unfold Model.S; simp only [ht, sum_const, card_univ, nsmul_eq_mul, hpdef]
  set v : ℝ := t / (1 + (p - 1) * t) with hv
  have hv0 : 0 < v := by rw [hv]; apply div_pos ht0; nlinarith
  have hu : ∀ k, F.u k ^ 2 = v := by
    intro k
    unfold Model.u
    rw [Real.sq_sqrt (div_nonneg (F.t_pos k).le (F.gap_pos k).le), ht k, hS, hv]
    congr 1; ring
  have hupos := F.u_pos
  have huu : ∀ k, F.u k = Real.sqrt v := fun k => by
    rw [← hu k, Real.sqrt_sq (hupos k).le]
  have hraw : ∀ k, raw F.pcor univ k = (p - 1) * v := by
    intro k
    unfold raw
    rw [sum_congr rfl fun j hj => by
      rw [F.pcor_eq (ne_of_mem_erase hj).symm, huu k, huu j, Real.mul_self_sqrt hv0.le,
        abs_of_pos hv0]]
    rw [sum_const, card_erase_of_mem (mem_univ k), card_univ, nsmul_eq_mul,
      Nat.cast_sub (by omega : 1 ≤ Fintype.card ι), Nat.cast_one]
  have htot : ∑ k, raw F.pcor univ k = p * ((p - 1) * v) := by
    rw [sum_congr rfl fun k _ => hraw k, sum_const, card_univ, nsmul_eq_mul]
  unfold brm
  rw [hraw i, htot]
  have hA : 0 < (p - 1) * v := mul_pos (by linarith) hv0
  have hpA : 0 < p * ((p - 1) * v) := mul_pos (by linarith) hA
  have hden : 0 < 1 + (p - 1) * t := by
    have : 0 < (p - 1) * t := mul_pos (by linarith) ht0
    linarith
  rw [eq_comm, Real.sqrt_eq_iff_mul_self_eq
    (mul_nonneg (div_nonneg (by linarith) (by linarith)) (div_nonneg ht0.le hden.le))
    (div_nonneg hA.le (Real.sqrt_nonneg _))]
  have hX : Real.sqrt (p * ((p - 1) * v)) * Real.sqrt (p * ((p - 1) * v)) = p * ((p - 1) * v) :=
    Real.mul_self_sqrt hpA.le
  rw [div_mul_div_comm ((p - 1) * v) (Real.sqrt (p * ((p - 1) * v))), hX, hv]
  have hp0 : p ≠ 0 := by linarith
  have hp1 : p - 1 ≠ 0 := by linarith
  have hden' : 1 + (p - 1) * t ≠ 0 := hden.ne'
  have ht0' : t ≠ 0 := ht0.ne'
  field_simp

/-- **Corollary.** With `p` parallel items, every network loading is below `1/√p`, whatever the
factor loading. -/
theorem brm_parallel_lt {t : ℝ} (ht : ∀ i, F.t i = t) (hp : 2 ≤ Fintype.card ι) (i : ι) :
    brm F.pcor univ (∑ k, raw F.pcor univ k) i < 1 / Real.sqrt (Fintype.card ι : ℝ) := by
  rw [F.brm_parallel ht hp i]
  set p : ℝ := (Fintype.card ι : ℝ) with hpdef
  have hp' : (2 : ℝ) ≤ p := by rw [hpdef]; exact_mod_cast hp
  have ht0 : 0 < t := ht i ▸ F.t_pos i
  rw [show 1 / Real.sqrt p = Real.sqrt (1 / p) by rw [Real.sqrt_div' 1 (by linarith), Real.sqrt_one]]
  have hden : 0 < 1 + (p - 1) * t := by
    have : 0 < (p - 1) * t := mul_pos (by linarith) ht0
    linarith
  apply Real.sqrt_lt_sqrt
  · exact mul_nonneg (div_nonneg (by linarith) (by linarith)) (div_nonneg ht0.le hden.le)
  · rw [div_mul_div_comm, div_lt_div_iff₀ (mul_pos (by linarith) hden) (by linarith)]
    nlinarith

end OneFactorNetwork.Model

#print axioms NetworkLoadings.sum_pc_lt
#print axioms NetworkLoadings.mean_brm_lt
#print axioms NetworkLoadings.mean_brm_lt_thresholds
#print axioms FactorNetworks.SSModel.mean_brm_lt
#print axioms OneFactorNetwork.Model.brm_parallel
#print axioms OneFactorNetwork.Model.brm_parallel_lt
