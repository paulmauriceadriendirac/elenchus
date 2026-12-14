import NetworkCentrality

/-!
# Weighted clustering coefficients in one-factor networks

Network = population partial correlations of a one-factor model; by `Model.pcor_eq` the edge
weights are `uᵢuⱼ` with `u > 0`, and `u` orders items exactly as their communalities do
(`Model.u_lt_iff_h2`). Clustering coefficients are often read as a node's "redundancy". The two
weighted versions in qgraph behave in opposite ways here.

* `onnela_lt_iff`: with at least 4 items, Onnela's coefficient ranks items exactly by
  communality. `onnela_eq_of_card_three`: with 3 items all are equal.
* `zhang_lt_iff` (exact criterion) and `zhang_reversed`: Zhang's coefficient ranks a pair of
  items in **reverse** order of communality whenever every other item has `uₖ² ≤ 2uᵢuⱼ`.
  `zhang_top_two`: the best indicator always has lower Zhang clustering than the second best.
  `zhang_reverses_all`: if all `u` lie within a factor `√2` of each other, Zhang's coefficient
  reverses the communality order completely.

Both coefficients are written for a complete weighted graph, normalized by an arbitrary
`m > 0` (qgraph uses the largest weight; the results hold for every `m`).
-/

open Finset

set_option linter.unusedSectionVars false
set_option linter.unusedSimpArgs false
set_option linter.deprecated false

namespace OneFactorNetwork

variable {ι : Type*} [Fintype ι] [DecidableEq ι]

/-! ## Definitions -/

/-- Zhang and Horvath's weighted clustering coefficient (qgraph's `clustZhang`) on the complete
graph with weights `W`, normalized by `m`. -/
noncomputable def zhang (W : ι → ι → ℝ) (m : ℝ) (i : ι) : ℝ :=
  (∑ j ∈ univ.erase i, ∑ k ∈ (univ.erase i).erase j, W i j / m * (W j k / m) * (W k i / m)) /
    ((∑ j ∈ univ.erase i, W i j / m) ^ 2 - ∑ j ∈ univ.erase i, (W i j / m) ^ 2)

/-- Onnela et al.'s weighted clustering coefficient (qgraph's `clustOnnela`) on the complete
graph with weights `W`, normalized by `m`; every node has `p − 1` neighbours. -/
noncomputable def onnela (W : ι → ι → ℝ) (m : ℝ) (i : ι) : ℝ :=
  (∑ j ∈ univ.erase i, ∑ k ∈ (univ.erase i).erase j,
      (W i j / m * (W j k / m) * (W k i / m)) ^ ((1 : ℝ) / 3)) /
    (((Fintype.card ι : ℝ) - 1) * ((Fintype.card ι : ℝ) - 2))

/-- Only off-diagonal weights enter. -/
lemma zhang_congr {W W' : ι → ι → ℝ} (h : ∀ a b, a ≠ b → W a b = W' a b) (m : ℝ) (i : ι) :
    zhang W m i = zhang W' m i := by
  unfold zhang
  have h1 : ∀ j ∈ univ.erase i, W i j = W' i j := fun j hj => h i j (ne_of_mem_erase hj).symm
  rw [show (∑ j ∈ univ.erase i, ∑ k ∈ (univ.erase i).erase j, W i j / m * (W j k / m) * (W k i / m))
      = ∑ j ∈ univ.erase i, ∑ k ∈ (univ.erase i).erase j, W' i j / m * (W' j k / m) * (W' k i / m)
      from sum_congr rfl fun j hj => sum_congr rfl fun k hk => by
        rw [h i j (ne_of_mem_erase hj).symm, h j k (ne_of_mem_erase hk).symm,
          h k i (ne_of_mem_erase (mem_of_mem_erase hk))],
    show (∑ j ∈ univ.erase i, W i j / m) = ∑ j ∈ univ.erase i, W' i j / m
      from sum_congr rfl fun j hj => by rw [h1 j hj],
    show (∑ j ∈ univ.erase i, (W i j / m) ^ 2) = ∑ j ∈ univ.erase i, (W' i j / m) ^ 2
      from sum_congr rfl fun j hj => by rw [h1 j hj]]

lemma onnela_congr {W W' : ι → ι → ℝ} (h : ∀ a b, a ≠ b → W a b = W' a b) (m : ℝ) (i : ι) :
    onnela W m i = onnela W' m i := by
  unfold onnela
  rw [show (∑ j ∈ univ.erase i, ∑ k ∈ (univ.erase i).erase j,
        (W i j / m * (W j k / m) * (W k i / m)) ^ ((1 : ℝ) / 3))
      = ∑ j ∈ univ.erase i, ∑ k ∈ (univ.erase i).erase j,
        (W' i j / m * (W' j k / m) * (W' k i / m)) ^ ((1 : ℝ) / 3)
      from sum_congr rfl fun j hj => sum_congr rfl fun k hk => by
        rw [h i j (ne_of_mem_erase hj).symm, h j k (ne_of_mem_erase hk).symm,
          h k i (ne_of_mem_erase (mem_of_mem_erase hk))]]

/-! ## Algebra of sums -/

/-- `Q₁(f, E) = (∑ f)² − ∑ f² = ∑_{k ≠ l} f_k f_l`. -/
noncomputable def Q1 (f : ι → ℝ) (E : Finset ι) : ℝ := (∑ k ∈ E, f k) ^ 2 - ∑ k ∈ E, f k ^ 2

lemma double_sum_erase (E : Finset ι) (f : ι → ι → ℝ) :
    ∑ j ∈ E, ∑ k ∈ E.erase j, f j k = ∑ j ∈ E, ∑ k ∈ E, f j k - ∑ j ∈ E, f j j := by
  rw [← sum_sub_distrib]
  exact sum_congr rfl fun j hj => sum_erase_eq_sub hj

lemma Q1_eq (f : ι → ℝ) (E : Finset ι) :
    Q1 f E = ∑ k ∈ E, f k * (∑ l ∈ E, f l - f k) := by
  unfold Q1
  simp only [mul_sub, sum_sub_distrib, ← sum_mul, sq]

lemma Q1_nonneg {f : ι → ℝ} (hf : ∀ k, 0 ≤ f k) (E : Finset ι) : 0 ≤ Q1 f E := by
  rw [Q1_eq]
  exact sum_nonneg fun k hk => mul_nonneg (hf k)
    (sub_nonneg.2 (single_le_sum (fun l _ => hf l) hk))

lemma Q1_pos {f : ι → ℝ} (hf : ∀ k, 0 < f k) {E : Finset ι} {k l : ι} (hk : k ∈ E) (hl : l ∈ E)
    (hkl : k ≠ l) : 0 < Q1 f E := by
  rw [Q1_eq]
  have hterm : ∀ x ∈ E, 0 ≤ f x * (∑ y ∈ E, f y - f x) := fun x hx =>
    mul_nonneg (hf x).le (sub_nonneg.2 (single_le_sum (fun y _ => (hf y).le) hx))
  have hgap : f l ≤ ∑ y ∈ E, f y - f k := by
    rw [← sum_erase_eq_sub hk]
    exact single_le_sum (fun y _ => (hf y).le) (mem_erase.2 ⟨hkl.symm, hl⟩)
  calc 0 < f k * (∑ y ∈ E, f y - f k) := mul_pos (hf k) (lt_of_lt_of_le (hf l) hgap)
    _ ≤ ∑ x ∈ E, f x * (∑ y ∈ E, f y - f x) := single_le_sum hterm hk

/-- Splitting off one element: `Q₁(f, insert j R) = Q₁(f, R) + 2 f_j ∑_R f`. -/
lemma sum_split {f : ι → ℝ} {E : Finset ι} {j : ι} (hj : j ∈ E) :
    ∑ k ∈ E, f k = f j + ∑ k ∈ E.erase j, f k := (add_sum_erase E f hj).symm

/-! ## Zhang's coefficient on a product network -/

section Zhang

variable (u : ι → ℝ)

/-- `Q₂(E) = (∑ u²)² − ∑ u⁴`. -/
noncomputable def Q2 (E : Finset ι) : ℝ := (∑ k ∈ E, u k ^ 2) ^ 2 - ∑ k ∈ E, u k ^ 4

variable {u}

lemma zhang_prod (hu : ∀ k, 0 < u k) {m : ℝ} (hm : 0 < m) (i : ι) :
    zhang (fun a b => u a * u b) m i = Q2 u (univ.erase i) / Q1 u (univ.erase i) / m := by
  unfold zhang Q1 Q2
  dsimp only
  set E := univ.erase i
  have hui := hu i
  rw [double_sum_erase]
  have hn : ∑ j ∈ E, ∑ k ∈ E, u i * u j / m * (u j * u k / m) * (u k * u i / m)
      = u i ^ 2 / m ^ 3 * (∑ k ∈ E, u k ^ 2) ^ 2 := by
    rw [sq (∑ k ∈ E, u k ^ 2), sum_mul_sum, mul_sum]
    refine sum_congr rfl fun j _ => ?_
    rw [mul_sum]
    refine sum_congr rfl fun k _ => ?_
    field_simp
  have hd : ∑ j ∈ E, u i * u j / m * (u j * u j / m) * (u j * u i / m)
      = u i ^ 2 / m ^ 3 * ∑ k ∈ E, u k ^ 4 := by
    rw [mul_sum]; refine sum_congr rfl fun j _ => ?_; field_simp
  have h1 : (∑ j ∈ E, u i * u j / m) = u i / m * ∑ k ∈ E, u k := by
    rw [mul_sum]; refine sum_congr rfl fun j _ => ?_; ring
  have h2 : ∑ j ∈ E, (u i * u j / m) ^ 2 = (u i / m) ^ 2 * ∑ k ∈ E, u k ^ 2 := by
    rw [mul_sum]; refine sum_congr rfl fun j _ => ?_; ring
  rw [hn, hd, h1, h2]
  rw [show u i ^ 2 / m ^ 3 * (∑ k ∈ E, u k ^ 2) ^ 2 - u i ^ 2 / m ^ 3 * ∑ k ∈ E, u k ^ 4
        = u i ^ 2 / m ^ 3 * ((∑ k ∈ E, u k ^ 2) ^ 2 - ∑ k ∈ E, u k ^ 4) by ring,
    show (u i / m * ∑ k ∈ E, u k) ^ 2 - (u i / m) ^ 2 * ∑ k ∈ E, u k ^ 2
        = (u i / m) ^ 2 * ((∑ k ∈ E, u k) ^ 2 - ∑ k ∈ E, u k ^ 2) by ring,
    mul_div_mul_comm]
  have hc : u i ^ 2 / m ^ 3 / (u i / m) ^ 2 = 1 / m := by field_simp
  rw [hc]
  ring

/-- Data of the pair `i, j`: the remaining items `R`, with `U = ∑_R u`, `B = ∑_R u²`,
`F = ∑_R u⁴`. The bracket below decides the order of `zhang i` and `zhang j`. -/
noncomputable def bracket (u : ι → ℝ) (i j : ι) : ℝ :=
  let R := (univ.erase i).erase j
  let U := ∑ k ∈ R, u k
  let B := ∑ k ∈ R, u k ^ 2
  let F := ∑ k ∈ R, u k ^ 4
  B * (U ^ 2 - B) * (u i + u j) + 2 * B * U * u i * u j - U * (B ^ 2 - F)

/-- **Exact criterion.** For distinct items `i, j` with at least one other item,
`zhang i < zhang j ↔ 0 < (uᵢ − uⱼ) · bracket i j`. -/
theorem zhang_lt_iff (hu : ∀ k, 0 < u k) {m : ℝ} (hm : 0 < m) {i j : ι} (hij : i ≠ j)
    (h3 : ∃ k, k ≠ i ∧ k ≠ j) :
    zhang (fun a b => u a * u b) m i < zhang (fun a b => u a * u b) m j ↔
      0 < (u i - u j) * bracket u i j := by
  rw [zhang_prod hu hm, zhang_prod hu hm, div_lt_div_iff_of_pos_right hm]
  set R := (univ.erase i).erase j with hR
  have hR' : (univ.erase j).erase i = R := by rw [hR, erase_right_comm]
  have hji : j ∈ univ.erase i := mem_erase.2 ⟨hij.symm, mem_univ j⟩
  have hij' : i ∈ univ.erase j := mem_erase.2 ⟨hij, mem_univ i⟩
  obtain ⟨k, hki, hkj⟩ := h3
  have hkR : k ∈ R := mem_erase.2 ⟨hkj, mem_erase.2 ⟨hki, mem_univ k⟩⟩
  set U := ∑ k ∈ R, u k with hU
  set B := ∑ k ∈ R, u k ^ 2 with hB
  set F := ∑ k ∈ R, u k ^ 4 with hF
  have hUpos : 0 < U := lt_of_lt_of_le (hu k) (single_le_sum (fun l _ => (hu l).le) hkR)
  have hQR : 0 ≤ U ^ 2 - B := Q1_nonneg (fun l => (hu l).le) R
  have eQ1i : Q1 u (univ.erase i) = U ^ 2 - B + 2 * u j * U := by
    unfold Q1; rw [sum_split hji, sum_split (f := fun k => u k ^ 2) hji]; ring
  have eQ1j : Q1 u (univ.erase j) = U ^ 2 - B + 2 * u i * U := by
    unfold Q1; rw [sum_split hij', sum_split (f := fun k => u k ^ 2) hij', hR']; ring
  have eQ2i : Q2 u (univ.erase i) = B ^ 2 - F + 2 * u j ^ 2 * B := by
    unfold Q2; rw [sum_split (f := fun k => u k ^ 2) hji, sum_split (f := fun k => u k ^ 4) hji]
    ring
  have eQ2j : Q2 u (univ.erase j) = B ^ 2 - F + 2 * u i ^ 2 * B := by
    unfold Q2
    rw [sum_split (f := fun k => u k ^ 2) hij', sum_split (f := fun k => u k ^ 4) hij', hR']
    ring
  have hdi : 0 < U ^ 2 - B + 2 * u j * U := by have := hu j; positivity
  have hdj : 0 < U ^ 2 - B + 2 * u i * U := by have := hu i; positivity
  rw [eQ1i, eQ1j, eQ2i, eQ2j, div_lt_div_iff₀ hdi hdj]
  have key : (B ^ 2 - F + 2 * u i ^ 2 * B) * (U ^ 2 - B + 2 * u j * U)
      - (B ^ 2 - F + 2 * u j ^ 2 * B) * (U ^ 2 - B + 2 * u i * U)
      = 2 * ((u i - u j) * bracket u i j) := by
    simp only [bracket, ← hR, ← hU, ← hB, ← hF]
    ring
  constructor
  · intro h; linarith
  · intro h; linarith

/-- The bracket is positive whenever every other item satisfies `uₖ² ≤ 2uᵢuⱼ`. -/
lemma bracket_pos (hu : ∀ k, 0 < u k) {i j : ι} (_hij : i ≠ j) (h3 : ∃ k, k ≠ i ∧ k ≠ j)
    (hband : ∀ k, k ≠ i → k ≠ j → u k ^ 2 ≤ 2 * u i * u j) : 0 < bracket u i j := by
  unfold bracket
  set R := (univ.erase i).erase j with hR
  obtain ⟨k, hki, hkj⟩ := h3
  have hkR : k ∈ R := mem_erase.2 ⟨hkj, mem_erase.2 ⟨hki, mem_univ k⟩⟩
  have hRmem : ∀ l ∈ R, l ≠ i ∧ l ≠ j := fun l hl =>
    ⟨ne_of_mem_erase (mem_of_mem_erase hl), ne_of_mem_erase hl⟩
  have hui := hu i
  have huj := hu j
  set M := Real.sqrt (2 * u i * u j) with hM
  have hM2 : M ^ 2 = 2 * u i * u j := Real.sq_sqrt (by positivity)
  have hMpos : 0 < M := Real.sqrt_pos.2 (by positivity)
  have hMs : M < u i + u j := by
    rw [hM, Real.sqrt_lt' (by positivity)]
    nlinarith [sq_nonneg (u i - u j)]
  have hle : ∀ l ∈ R, u l ≤ M := by
    intro l hl
    obtain ⟨hli, hlj⟩ := hRmem l hl
    rw [hM, ← Real.sqrt_sq (hu l).le]
    exact Real.sqrt_le_sqrt (hband l hli hlj)
  set U := ∑ l ∈ R, u l with hU
  set B := ∑ l ∈ R, u l ^ 2 with hB
  set F := ∑ l ∈ R, u l ^ 4 with hF
  have hUpos : 0 < U := lt_of_lt_of_le (hu k) (single_le_sum (fun l _ => (hu l).le) hkR)
  have hBpos : 0 < B :=
    lt_of_lt_of_le (pow_pos (hu k) 2) (single_le_sum (f := fun l => u l ^ 2)
      (fun l _ => (pow_pos (hu l) 2).le) hkR)
  have hFpos : 0 < F :=
    lt_of_lt_of_le (pow_pos (hu k) 4) (single_le_sum (f := fun l => u l ^ 4)
      (fun l _ => (pow_pos (hu l) 4).le) hkR)
  have hQ : 0 ≤ U ^ 2 - B := Q1_nonneg (fun l => (hu l).le) R
  have hBMU : B ≤ M * U := by
    rw [hB, hU, mul_sum]
    exact sum_le_sum fun l hl => by
      have := hle l hl; have := hu l; nlinarith
  have hdec : B * (U ^ 2 - B) * (u i + u j) + 2 * B * U * u i * u j - U * (B ^ 2 - F)
      = (u i + u j - M) * B * (U ^ 2 - B) + U * B * (M * U - B) + M * B * (M * U - B)
        + U * F + (2 * u i * u j - M ^ 2) * B * U := by ring
  rw [hdec, hM2, sub_self, zero_mul, zero_mul, add_zero]
  have t1 : 0 ≤ (u i + u j - M) * B * (U ^ 2 - B) :=
    mul_nonneg (mul_nonneg (by linarith) hBpos.le) hQ
  have t2 : 0 ≤ U * B * (M * U - B) := mul_nonneg (by positivity) (by linarith)
  have t3 : 0 ≤ M * B * (M * U - B) := mul_nonneg (by positivity) (by linarith)
  have t4 : 0 < U * F := mul_pos hUpos hFpos
  linarith

/-- **Reversal.** If `uᵢ > uⱼ` and every other item has `uₖ² ≤ 2uᵢuⱼ`, then item `i` has the
*lower* Zhang clustering. -/
theorem zhang_reversed (hu : ∀ k, 0 < u k) {m : ℝ} (hm : 0 < m) {i j : ι} (hij : i ≠ j)
    (h3 : ∃ k, k ≠ i ∧ k ≠ j) (hband : ∀ k, k ≠ i → k ≠ j → u k ^ 2 ≤ 2 * u i * u j)
    (hlt : u j < u i) :
    zhang (fun a b => u a * u b) m i < zhang (fun a b => u a * u b) m j :=
  (zhang_lt_iff hu hm hij h3).2 (mul_pos (sub_pos.2 hlt) (bracket_pos hu hij h3 hband))

end Zhang

/-! ## Onnela's coefficient on a product network -/

section Onnela

variable {u : ι → ℝ}

/-- `aₖ = (uₖ²)^{1/3}`, the cube root of the squared node factor. -/
noncomputable def cr (u : ι → ℝ) (k : ι) : ℝ := (u k ^ 2) ^ ((1 : ℝ) / 3)

lemma cr_pos (hu : ∀ k, 0 < u k) (k : ι) : 0 < cr u k :=
  Real.rpow_pos_of_pos (pow_pos (hu k) 2) _

lemma cr_lt_iff (hu : ∀ k, 0 < u k) {i j : ι} : cr u i < cr u j ↔ u i < u j := by
  have hi := hu i
  have hj := hu j
  constructor
  · intro h
    by_contra h'
    have h2 : u j ^ 2 ≤ u i ^ 2 := pow_le_pow_left₀ hj.le (not_lt.mp h') 2
    have := Real.rpow_le_rpow (pow_pos hj 2).le h2 (by norm_num : (0 : ℝ) ≤ 1 / 3)
    unfold cr at h
    linarith
  · intro h
    have h2 : u i ^ 2 < u j ^ 2 := pow_lt_pow_left₀ h hi.le (by norm_num)
    exact Real.rpow_lt_rpow (pow_pos hi 2).le h2 (by norm_num)

lemma onnela_term (hu : ∀ k, 0 < u k) {m : ℝ} (hm : 0 < m) (i j k : ι) :
    (u i * u j / m * (u j * u k / m) * (u k * u i / m)) ^ ((1 : ℝ) / 3)
      = cr u i * cr u j * cr u k / m := by
  have hi := hu i; have hj := hu j; have hk := hu k
  have h : u i * u j / m * (u j * u k / m) * (u k * u i / m)
      = u i ^ 2 * u j ^ 2 * u k ^ 2 / m ^ 3 := by field_simp
  rw [h, Real.div_rpow (by positivity) (by positivity),
    Real.mul_rpow (by positivity) (by positivity), Real.mul_rpow (by positivity) (by positivity)]
  have hm3 : (m ^ 3) ^ ((1 : ℝ) / 3) = m := by
    rw [show ((1 : ℝ) / 3) = ((3 : ℕ) : ℝ)⁻¹ by norm_num]
    exact Real.pow_rpow_inv_natCast hm.le (by norm_num)
  rw [hm3]
  rfl

lemma onnela_prod (hu : ∀ k, 0 < u k) {m : ℝ} (hm : 0 < m) (i : ι) :
    onnela (fun a b => u a * u b) m i
      = cr u i / m * Q1 (cr u) (univ.erase i) /
        (((Fintype.card ι : ℝ) - 1) * ((Fintype.card ι : ℝ) - 2)) := by
  unfold onnela
  dsimp only
  congr 1
  rw [sum_congr rfl fun j _ => sum_congr rfl fun k _ => onnela_term hu hm i j k,
    double_sum_erase]
  unfold Q1
  rw [sq, sum_mul_sum, mul_sub, mul_sum, mul_sum]
  congr 1
  · refine sum_congr rfl fun j _ => ?_
    rw [mul_sum]
    refine sum_congr rfl fun k _ => ?_
    ring
  · refine sum_congr rfl fun j _ => ?_
    ring

/-- **Onnela ranks by `u` with ≥ 4 items.** -/
theorem onnela_lt_iff (hu : ∀ k, 0 < u k) {m : ℝ} (hm : 0 < m) (h4 : 4 ≤ Fintype.card ι)
    {i j : ι} (hij : i ≠ j) :
    onnela (fun a b => u a * u b) m i < onnela (fun a b => u a * u b) m j ↔ u i < u j := by
  rw [onnela_prod hu hm, onnela_prod hu hm]
  have hp : (4 : ℝ) ≤ Fintype.card ι := by exact_mod_cast h4
  have hN : 0 < ((Fintype.card ι : ℝ) - 1) * ((Fintype.card ι : ℝ) - 2) := by
    apply mul_pos <;> linarith
  rw [div_lt_div_iff_of_pos_right hN, ← cr_lt_iff hu]
  set R := (univ.erase i).erase j with hR
  have hR' : (univ.erase j).erase i = R := by rw [hR, erase_right_comm]
  have hji : j ∈ univ.erase i := mem_erase.2 ⟨hij.symm, mem_univ j⟩
  have hij' : i ∈ univ.erase j := mem_erase.2 ⟨hij, mem_univ i⟩
  -- two distinct items in `R`
  have hcardR : 2 ≤ R.card := by
    rw [hR, card_erase_of_mem hji, card_erase_of_mem (mem_univ i), card_univ]
    omega
  obtain ⟨k, hk, l, hl, hkl⟩ := one_lt_card.1 (by omega : 1 < R.card)
  have hPR : 0 < Q1 (cr u) R := Q1_pos (cr_pos hu) hk hl hkl
  set A := ∑ x ∈ R, cr u x with hA
  set C := ∑ x ∈ R, cr u x ^ 2 with hC
  have eI : Q1 (cr u) (univ.erase i) = A ^ 2 - C + 2 * cr u j * A := by
    unfold Q1; rw [sum_split hji, sum_split (f := fun x => cr u x ^ 2) hji]; ring
  have eJ : Q1 (cr u) (univ.erase j) = A ^ 2 - C + 2 * cr u i * A := by
    unfold Q1; rw [sum_split hij', sum_split (f := fun x => cr u x ^ 2) hij', hR']; ring
  have ePR : Q1 (cr u) R = A ^ 2 - C := rfl
  rw [eI, eJ]
  have hmi : 0 < 1 / m := by positivity
  have key : cr u j / m * (A ^ 2 - C + 2 * cr u i * A) - cr u i / m * (A ^ 2 - C + 2 * cr u j * A)
      = (1 / m) * ((cr u j - cr u i) * (A ^ 2 - C)) := by ring
  rw [ePR] at hPR
  constructor
  · intro h
    by_contra h'
    have h'' : 0 ≤ cr u i - cr u j := by linarith [not_lt.mp h']
    have : 0 ≤ (1 / m) * ((cr u i - cr u j) * (A ^ 2 - C)) :=
      mul_nonneg hmi.le (mul_nonneg h'' hPR.le)
    nlinarith
  · intro h
    have : 0 < (1 / m) * ((cr u j - cr u i) * (A ^ 2 - C)) :=
      mul_pos hmi (mul_pos (by linarith) hPR)
    linarith

/-- With exactly 3 items, Onnela's coefficient is the same for every item. -/
theorem onnela_eq_of_card_three (hu : ∀ k, 0 < u k) {m : ℝ} (hm : 0 < m)
    (h3 : Fintype.card ι = 3) (i j : ι) :
    onnela (fun a b => u a * u b) m i = onnela (fun a b => u a * u b) m j := by
  by_cases hij : i = j
  · rw [hij]
  rw [onnela_prod hu hm, onnela_prod hu hm]
  set R := (univ.erase i).erase j with hR
  have hR' : (univ.erase j).erase i = R := by rw [hR, erase_right_comm]
  have hji : j ∈ univ.erase i := mem_erase.2 ⟨Ne.symm hij, mem_univ j⟩
  have hij' : i ∈ univ.erase j := mem_erase.2 ⟨hij, mem_univ i⟩
  have hcardR : R.card = 1 := by
    rw [hR, card_erase_of_mem hji, card_erase_of_mem (mem_univ i), card_univ]
    omega
  obtain ⟨k, hk⟩ := card_eq_one.1 hcardR
  have eI : Q1 (cr u) (univ.erase i) = 2 * cr u j * cr u k := by
    unfold Q1; rw [sum_split hji, sum_split (f := fun x => cr u x ^ 2) hji]
    rw [← hR, hk]; simp; ring
  have eJ : Q1 (cr u) (univ.erase j) = 2 * cr u i * cr u k := by
    unfold Q1; rw [sum_split hij', sum_split (f := fun x => cr u x ^ 2) hij', hR', hk]
    simp; ring
  rw [eI, eJ]
  ring

end Onnela

/-! ## The one-factor model -/

namespace Model

variable (F : Model ι)

/-- Network weights `|ρᵢⱼ|`. -/
noncomputable def W (a b : ι) : ℝ := |F.pcor a b|

lemma W_eq {a b : ι} (h : a ≠ b) : F.W a b = F.u a * F.u b := by
  unfold W; rw [F.pcor_eq h, abs_of_pos (mul_pos (F.u_pos a) (F.u_pos b))]

/-- **Theorem (Onnela).** With at least 4 items, Onnela's weighted clustering coefficient ranks
items exactly by communality. -/
theorem onnela_lt_iff_h2 {m : ℝ} (hm : 0 < m) (h4 : 4 ≤ Fintype.card ι) {i j : ι} (hij : i ≠ j) :
    onnela F.W m i < onnela F.W m j ↔ F.h2 i < F.h2 j := by
  rw [onnela_congr (fun a b h => F.W_eq h) m i, onnela_congr (fun a b h => F.W_eq h) m j,
    onnela_lt_iff F.u_pos hm h4 hij, F.u_lt_iff_h2]

/-- With exactly 3 items, all items have the same Onnela coefficient. -/
theorem onnela_eq_three {m : ℝ} (hm : 0 < m) (h3 : Fintype.card ι = 3) (i j : ι) :
    onnela F.W m i = onnela F.W m j := by
  rw [onnela_congr (fun a b h => F.W_eq h) m i, onnela_congr (fun a b h => F.W_eq h) m j]
  exact onnela_eq_of_card_three F.u_pos hm h3 i j

/-- **Theorem (Zhang, exact).** For distinct items with at least one other item,
`zhang i < zhang j ↔ 0 < (uᵢ − uⱼ) · bracket`. -/
theorem zhang_lt_iff' {m : ℝ} (hm : 0 < m) {i j : ι} (hij : i ≠ j) (h3 : ∃ k, k ≠ i ∧ k ≠ j) :
    zhang F.W m i < zhang F.W m j ↔ 0 < (F.u i - F.u j) * bracket F.u i j := by
  rw [zhang_congr (fun a b h => F.W_eq h) m i, zhang_congr (fun a b h => F.W_eq h) m j]
  exact zhang_lt_iff F.u_pos hm hij h3

/-- **Theorem (Zhang: the best indicator looks least redundant).** If item `i` has the highest
communality and `j` the second highest (ties allowed below `j`), then `i` has strictly *lower*
Zhang clustering than `j`. -/
theorem zhang_top_two {m : ℝ} (hm : 0 < m) {i j : ι} (hij : i ≠ j) (h3 : ∃ k, k ≠ i ∧ k ≠ j)
    (hlt : F.h2 j < F.h2 i) (hsecond : ∀ k, k ≠ i → k ≠ j → F.h2 k ≤ F.h2 j) :
    zhang F.W m i < zhang F.W m j := by
  rw [zhang_congr (fun a b h => F.W_eq h) m i, zhang_congr (fun a b h => F.W_eq h) m j]
  have hu := F.u_pos
  have hlt' : F.u j < F.u i := F.u_lt_iff_h2.2 hlt
  refine zhang_reversed hu hm hij h3 (fun k hki hkj => ?_) hlt'
  have hk : F.u k ≤ F.u j := not_lt.mp fun h => not_lt.mpr (hsecond k hki hkj) (F.u_lt_iff_h2.1 h)
  have := hu k; have := hu j; have := hu i
  nlinarith

/-- **Theorem (Zhang reverses the order).** If all node factors lie within a factor `√2` of each
other (`uₖ² ≤ 2uₗ²` for all `k, l`), then with at least 3 items, Zhang's weighted clustering
coefficient ranks items in exactly the reverse order of their communalities. -/
theorem zhang_reverses_all {m : ℝ} (hm : 0 < m) (h3 : 3 ≤ Fintype.card ι)
    (hband : ∀ k l, F.u k ^ 2 ≤ 2 * F.u l ^ 2) {i j : ι} (hij : i ≠ j) :
    zhang F.W m i < zhang F.W m j ↔ F.h2 j < F.h2 i := by
  have hu := F.u_pos
  have hk : ∃ k, k ≠ i ∧ k ≠ j := by
    by_contra hcon
    push Not at hcon
    have hsub : univ ⊆ ({i, j} : Finset ι) := fun k _ => by
      by_cases hki : k = i
      · simp [hki]
      · simp [hcon k hki]
    have := card_le_card hsub
    rw [card_univ, card_pair hij] at this
    omega
  have hb : ∀ k, k ≠ i → k ≠ j → F.u k ^ 2 ≤ 2 * F.u i * F.u j := by
    intro k _ _
    rcases le_total (F.u i) (F.u j) with h | h
    · have := hband k i; have := hu i; nlinarith
    · have := hband k j; have := hu j; nlinarith
  rw [F.zhang_lt_iff' hm hij hk, ← F.u_lt_iff_h2]
  have hbr := bracket_pos hu hij hk hb
  constructor
  · intro h
    by_contra h'
    have : F.u i - F.u j ≤ 0 := by linarith [not_lt.mp h']
    nlinarith
  · intro h
    exact mul_pos (by linarith) hbr

end Model

end OneFactorNetwork

#print axioms OneFactorNetwork.Model.onnela_lt_iff_h2
#print axioms OneFactorNetwork.Model.onnela_eq_three
#print axioms OneFactorNetwork.Model.zhang_lt_iff'
#print axioms OneFactorNetwork.Model.zhang_top_two
#print axioms OneFactorNetwork.Model.zhang_reverses_all
