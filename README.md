# lean-theorems

Machine-checked theorems in Lean 4 + Mathlib, written by Claude (Anthropic's AI model) in
conversation with the repository owner, December 2026.

Every main theorem compiles with no `sorry` and depends only on Lean's three standard axioms
(`propext`, `Classical.choice`, `Quot.sound`); the files print this with `#print axioms`. Each
module was also replayed with `leanchecker` and re-checked by the independent type checker
[nanoda](https://github.com/ammkrn/nanoda_lib) from a `lean4export` dump.

**On novelty.** "New" below means *not found in a literature search*, not a guarantee. Prior
work that a result builds on or overlaps with is listed next to it. The definitions are the
part a type checker cannot vet: read them before trusting a statement.

## Contents

| File | Main theorems | Status |
|---|---|---|
| `ConwaySoldiers.lean` | Conway's Soldiers on the plane, and on boards of finite width | Part 1 known; Part 2 new as far as found |
| `ConwayStripMin.lean` | On the 3- and 4-wide boards, the smallest army reaching row 3 has exactly 10 soldiers | New as far as found |
| `ConwayMinArmies.lean` | The smallest army reaching the top reachable row, for every width up to 8 | New as far as found |
| `ConwayLevel4.lean` | On the unbounded board, row 4 needs exactly 20 soldiers; hence the smallest army for every width | Value 20 known; short pagoda proof new as far as found |
| `NetworkCentrality.lean` | Exact centrality in the partial-correlation network of a one-factor model | Product form known; centrality results new as far as found |
| `FactorNetworks.lean` | Correlated-factor (simple-structure) models: block-product networks, centrality, bridge strength, betweenness | New as far as found |
| `EGAModularity.lean` | Exact population boundary for modularity-based EGA with two correlated factors | Modularity half standard; factor-model link new as far as found |
| `EGAMultiFactor.lean` | The same boundary for `K` equicorrelated factors | New as far as found |
| `Bifactor.lean` | Exact sign rule for between-group partial correlations in bifactor models; higher-order g models have only positive bridges | New as far as found |
| `NegativeBridges.lean` | Correlated factors: bridge signs ignore the bridged clusters' own measurement; exact three-factor rule `φ₀₁ < φ₀₂φ₁₂H₂` for negative bridges | New as far as found |
| `Clustering.lean` | One-factor networks: Onnela clustering ranks items by communality; Zhang clustering ranks them in reverse | New as far as found |
| `NetworkLoadings.lean` | Network loadings (EGAnet's default) average below `1/√n` in any community with nonnegative edges; exact value for parallel items | Inequality elementary; consequences new as far as found |
| `LocalDependence.lean` | One factor with correlated residuals: exact edge signs; one correlated residual can flip every edge of an item | New as far as found |
| `EGAUnequal.lean` | EGA boundary for two factors of unequal size and item quality; more items never hurt, balanced splits are best | Graph half follows from the standard merge criterion; factor-model results new as far as found |
| `EGAManyFactors.lean` | Exact EGA boundary for any number of factors of any sizes: only merges of two factors have to be checked; with 3 or more factors, a long enough scale merges two others | Mechanism is the known resolution limit; exact criterion and factor-model results new as far as found |
| `EGALongScale.lean` | The same failure for any positive-definite factor correlations; the only exception is a long factor that screens off the other two | New as far as found |
| `EGAAnyItems.lean` | Long scales merge other scales: arbitrary loadings and unique variances | New as far as found |

### 1. Conway's Soldiers (`ConwaySoldiers.lean`)

* `conway_soldiers` — no finite sequence of peg-solitaire jumps from a finite army in the
  half-plane `y ≤ 0` reaches row 5 (Conway 1961). Known result; an earlier Lean
  formalization exists at conways-soldiers.pages.dev.
* `strip_soldiers` — on a board of width `w` (columns `0..w-1`), the highest reachable row is
  `1, 1, 3, 3, 4, 4, 4, …` for `w = 1, 2, 3, 4, 5, 6, …`. Width 4 is a knife-edge: the
  total weight against row 4 is exactly 1, as in Conway's original argument. Width 2 needs a
  separate argument, because sideways jumps are impossible there. The reachability
  constructions (a 3×3 block plus one soldier for width 3; a 5×4 block plus one for width 5)
  were found by computer search and are checked move by move inside Lean.
* `four_columns` — an army starting in columns 0–3 never reaches row 4, even on the
  unbounded board.
* `min_army_width3_row3` (`ConwayStripMin.lean`) — on the 3-wide board the smallest army that
  reaches row 3 has exactly **10** soldiers (8 on the unbounded board). Two facts combine:
  `middle_dead_end` (nothing can jump sideways *into* the middle column, so a weight living on
  that column alone never increases: the middle column never gets past row 1) and `nine_fail`
  (any 9 cells weigh `ω³ + 2ω⁴ + 3ω⁵ + 3ω⁶ = 9 − 13ω < 1` against an edge target on row 3;
  the 10-soldier army weighs exactly 1, so every one of its moves must head straight for the
  target).
* `min_army_width4_row3` — on the 4-wide board the minimum is **still 10**, although Conway's
  weight allows 8 there (`conway_weight_allows_eight`: the 8 cells nearest the target `(1, 3)`
  weigh more than 1). The proof uses a different pagoda function, `g(x) · ω^{|y − 3|}` with
  column weights `g = (0, 1, ½, ½)` for an inner target. Because sideways jumps only meet the
  column weights, this is a valid pagoda function exactly when four inequalities like
  `g₁ ≤ g₂ + g₃` hold (`Pagoda4`). Any 9 cells then weigh at most `1 − ω⁵/2`.
* `min_army_table` (`ConwayMinArmies.lean`) — the smallest army that reaches the highest
  reachable row, for every width up to 8:

  | width | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 |
  |---|---|---|---|---|---|---|---|---|
  | highest row | 1 | 1 | 3 | 3 | 4 | 4 | 4 | 4 |
  | smallest army | 2 | 2 | 10 | 10 | **21** | **21** | 20 | 20 |

  Widths 5 and 6 cost one soldier more than the unbounded board's 20; width 7 is the narrowest
  board where 20 suffice (the 20-soldier play was found by computer search and is replayed in
  Lean). Lower bounds use separable pagoda functions `g(x) · ω^{|y − r|}` (`PagodaW`), one per
  target column, found by linear programming (`scripts/conway_min_armies/pagoda_lp.py`), with a
  threshold bound over the top cells of each column (`cells_bound_top`). On widths 7 and 8 the
  19 best cells weigh *exactly* 1 under Conway's weight, so the plain weight cannot exclude 19
  soldiers; column weights `(0, ½, ½, 1, ½, ½, 0)` and `(0, ω, ω², 1, ω, ω², ω³, ω⁴)` do. The 26
  per-column lemmas are generated by `scripts/conway_min_armies/gen_minarmies.py`.

* `twenty_needed`, `min_army_unbounded` (`ConwayLevel4.lean`) — on the **unbounded** board, no
  army of 19 or fewer soldiers reaches row 4, and 20 suffice. `min_army_all`: so the table is
  complete for every width: 2, 2, 10, 10, 21, 21, and 20 from width 7 on.

  The value 20 is old; the proof is short enough to check by hand. Put the target at `(0, 4)` and
  let `d` be the distance to it.
  1. The 19 best cells weigh exactly 1 under Conway's weight. So a 19-soldier army that succeeds
     has no slack: it is the 16 cells with `d ≤ 7` plus 3 of the 9 cells with `d = 8`, and every
     jump goes straight toward the target.
  2. The table below never increases under such a jump. It gives the target 42 and the 16 forced
     cells 38. Of the 9 cells at `d = 8`, the five with `x ≤ 0` get 0 and the other four at most 3.
  3. Three of those 9 cells include at most one with `x > 0` or at most one with `x < 0`. Reflect
     if necessary. The army then weighs at most 38 + 3 = 41 < 42.

  ```
  y= 4    0   2   2   4   6  10  16  26 [42] 24  18   9   9   6   3   3   0
  y= 3        0   2   2   4   6  10  16  26  15  11   6   5   2   3   0
  y= 2            0   2   2   4   6  10  16   9   7   3   4   4   0
  y= 1                0   2   2   4   6  10   6   4   3   1   2
  y= 0                    0   2   2   4   6   3   3   0   3
  y=-1                        0   2   2   4   3   1   3
  y=-2                            0   2   2   0   2
  y=-3                                0   2   3
  y=-4                                    0
  ```

  On `x ≤ 0` the entries are twice the Fibonacci numbers `F(8 − d)`. The table is not a product of
  a column weight and a row weight, and it is not symmetric. It has to be lopsided: no single
  weight excludes all 84 candidate armies at once (`scripts/conway_level4/pagoda_family.py`).

  *Prior work.* Bell, Hirschberg and Guerrero-Garcia (*INTEGERS* 7, 2007, #G07) state that Conway's
  weight only gives 19, that zero-slack 19-man armies exist, and that none of them reaches level 4.
  For that last point they cite Beasley (*The Ins and Outs of Peg Solitaire*) and Aigner (*Math.
  Mag.* 70, 1997), and they obtain 20 themselves from an integer program run in commercial solvers.
  Beasley's and Aigner's arguments were **not** checked here, so a hand proof like this one may
  already be in print.

  *Correction.* An earlier version of this README said that no pagoda function can prove the bound
  and that an exhaustive search is needed. That was wrong. The linear program behind the claim asked
  for one function that excludes all 84 armies; each army separately has one.
  `scripts/conway_level4/toward_search.py` still runs the exhaustive search as an independent check
  (0 of 84 armies succeed).

### 2. One-factor networks (`NetworkCentrality.lean`)

Model `X = λF + ε`, loadings `λᵢ > 0`; network = population partial correlations, distances
`1/|ρ|`.

* `pcor_eq` — `ρᵢⱼ = uᵢuⱼ`, with `uᵢ = √(tᵢ / (1 + Σ_{j≠i} tⱼ))`, `tᵢ = λᵢ²/θᵢ`. The product
  form is known (Salgueiro, Smith & McDonald, *Psychometrika* 2008).
* `strength_lt` — with at least 3 items, strength ranks items exactly by communality.
* `dist_is_shortest`, `farness_lt` — every shortest path is either direct or goes through the
  top-loading item; closeness ranks items exactly by communality.
* `strength_lt_sqrt` — with `p ≥ 2` items, every node's strength is below `√(p − 1)`, whatever
  the loadings (numerically sharp, never attained).
* `betweenness_zero` — every item except a top-loading one has betweenness 0.
  `via_top_le_iff`: the top item is on a shortest `x–y` path iff `uₓ + u_y ≤ u_top`.

Simulation studies (Hallquist, Wright & Molenaar 2021; Christensen & Golino 2021) reported
correlations of about .98, .94 and .74 between loadings and strength, closeness and
betweenness. These theorems give the exact population relationships.

### 3. Correlated factors with simple structure (`FactorNetworks.lean`)

* `BlockNet.*` (graph theory) — in any network with weights `κ(blk i, blk j)·vᵢ·vⱼ`, only a
  block maximum of `v` can lie inside a shortest path (`not_on_shortest_walk`). Within a
  block, strength, bridge strength and closeness are strictly increasing in `v`.
* `SSModel.pcor_eq` — for any number of factors with any positive-definite factor
  correlation matrix `Φ`, `ρᵢⱼ = N(f(i), f(j))·wᵢ·wⱼ` with `N = (Φ⁻¹ + D)⁻¹`.
* `model_strength_lt`, `model_farness_lt`, `model_bridge_lt`, `model_betweenness` — within each
  factor, strength, closeness and bridge strength rank items exactly by loading, and only
  each factor's top item can have betweenness. Bridge strength therefore varies across items
  with no cross-loadings at all: "bridge symptoms" are the best indicators of their own
  factor. (Compare Christensen, Garrido et al.'s simulation-based comment on bridge
  centrality.)

### 4–5. When can EGA recover the factors? (`EGAModularity.lean`, `EGAMultiFactor.lean`)

* `modQ_le`, `modQ_lt` — for any weighted graph, if every within-block entry of the
  modularity matrix is positive and every between-block entry negative, the block partition
  is the unique modularity maximizer.
* `two_block_recover`, `two_block_fail`, `K_block_*` — for `K` equal blocks with within weight
  `a` and between weight `b`, the planted partition is the unique maximizer iff
  `n·b < (n−1)·a`; otherwise a single community scores higher. This half is standard.
* `ega_recover`, `ega_fail` (two factors) and `egaK_recover`, `egaK_fail` (`K` equicorrelated
  factors) — with `n` parallel items per factor, `t = λ²/θ` and factor correlation `φ`, the
  between/within edge ratio is exactly `φ / (1 + n t (1 − φ)(1 + (K − 1)φ))` (`ratio_eq`).
  Modularity recovers the factors in the population iff
  `n·φ < (n − 1)(1 + n t (1 − φ)(1 + (K − 1)φ))`. More factors make recovery easier.

Critical factor correlations above which recovery fails, even with infinite data:

| items per factor, loading | K = 2 | K = 4 | K = 10 |
|---|---|---|---|
| 3, .4 | .80 | .86 | .93 |
| 4, .5 | .91 | .95 | .98 |
| 5, .6 | .96 | .98 | .99 |

These are statements about the modularity objective. Walktrap and Louvain only search it
heuristically; the failure direction applies to any method that compares candidate
partitions by modularity, since the single-community partition is always available.

### 6. Negative bridges in bifactor networks (`Bifactor.lean`)

Bifactor model `Xᵢ = gᵢG + hᵢS_{blk i} + εᵢ` (all factors uncorrelated). For group `b` let
`Δ_b = 1 + Σ_{k∈b} hₖ²/θₖ`, `U_b = Σ_{k∈b} gₖhₖ/θₖ`, `r_b = U_b/Δ_b`, and set
`vᵢ = gᵢ − hᵢ r_{blk i}`.

* `Sigma_inv` — exact closed-form precision matrix; `S_ge_one` — the general factor's Schur
  complement is at least 1 (Cauchy–Schwarz).
* `pcor_between`, `pcor_sign` — for items in different groups, the partial correlation is a
  positive multiple of `vᵢvⱼ`; its sign is exactly `sign(vᵢ)·sign(vⱼ)`.
* `pcor_neg_of` — an item whose ratio `gᵢ/hᵢ` falls below its group's `r_b` has a **negative**
  partial correlation with every item in another group with `vⱼ > 0`, although every loading
  and every correlation is positive. `example_negative_edge`: a concrete 3-item instance.
* `higherOrder_bridges_pos` — a higher-order g model (in its Schmid–Leiman bifactor form,
  where `g/h` is constant within each group) has **only positive** between-group partial
  correlations.

So negative edges between groups, which WAIS network studies do report, are impossible under a
higher-order g model but routine under a bifactor model: in random bifactor models with
uniform positive loadings (`scripts/check_bifactor.py`), 86% had at least one negative bridge.
This gives an exact network-level signature separating the two models.

### 7. Negative bridges between positively correlated factors (`NegativeBridges.lean`)

Same simple-structure model as section 3. Every edge between clusters `b` and `c` has the sign
of a single number `N(b, c)`.

* `bridge_sign_invariant` — that sign does not depend on how clusters `b` and `c` themselves are
  measured. Two models with the same factor correlations and the same measurement of the
  *other* clusters give every `b`–`c` edge the same sign, whatever the number of items, loadings
  and unique variances in `b` and `c`. (Proof: a resolvent identity, `Ncpl_row`, shows that
  changing one cluster rescales its row of `N` by a positive factor.)
* `bridge_sign_reduced` — for any number of factors: every edge between clusters `b` and `c`
  has the sign of the `(b, c)` entry of `(Φ⁻¹ + D')⁻¹`, where `D'` keeps the signal sums of the
  other clusters and sets those of `b` and `c` to zero. That entry is the covariance of factors
  `b` and `c` given the items of all other clusters.
* `N01_formula`, `bridge01_sign` — three factors:
  `N₀₁ · det(ΦD + 1) = φ₀₁(1 + S₂φ₂₂) − S₂φ₀₂φ₁₂` with `det(ΦD + 1) > 0`.
* `bridge01_neg_iff` — with standardized factors, the edges between clusters 0 and 1 are
  **negative iff `φ₀₁ < φ₀₂ · φ₁₂ · H₂`**, where `H₂ = S₂/(1 + S₂)` is the maximal reliability
  (Hancock and Mueller's coefficient H) of cluster 2. A weakly measured third cluster
  (`H₂ → 0`) gives the sign of `φ₀₁`; a perfectly measured one (`H₂ → 1`) gives the sign of the
  factors' partial correlation `φ₀₁ − φ₀₂φ₁₂`.
* `example_negative_bridge`, `example_cov_pos` — factor correlations `.2, .7, .7`, one item per
  factor with `λ = θ = 1`: every covariance is positive, yet the partial correlation between the
  items of factors 0 and 1 is negative.

The standard advice is that negative partial correlations should not occur under a common-cause
model with positive loadings (Holland and Rosenbaum 1986, as cited in Epskamp and Fried's 2018
tutorial on regularized partial correlation networks). That holds for one factor. With several
positively correlated factors, a negative edge between two clusters is exactly the signature of
the condition above, and it says nothing about the items in those two clusters.

### 8. Clustering coefficients in one-factor networks (`Clustering.lean`)

Clustering coefficients are read as a node's "redundancy" in psychological networks (Costantini
and Perugini 2014; Costantini et al. 2015). qgraph offers two weighted versions. On one-factor
networks they disagree completely.

* `onnela_lt_iff_h2` — with at least 4 items, Onnela's coefficient ranks items exactly by
  communality. `onnela_eq_three`: with 3 items, all items get the same value.
* `zhang_lt_iff'` — exact criterion for Zhang's coefficient: `zhangᵢ < zhangⱼ` iff
  `(uᵢ − uⱼ) · bracket > 0`, where the bracket depends on the other items' `u` through
  `∑u`, `∑u²` and `∑u⁴`.
* `zhang_top_two` — the item with the highest communality always has strictly **lower** Zhang
  clustering than the item with the second highest.
* `zhang_reverses_all` — if all node factors `uₖ` lie within a factor `√2` of each other,
  Zhang's coefficient ranks items in **exactly the reverse** order of their communalities.

So, read as redundancy, Zhang's coefficient makes the best indicator of the factor look the
*least* redundant. In random one-factor models (`scripts/check_clustering.py`, loadings
uniform on .3–.9), the median Spearman correlation between loadings and Zhang clustering was
−.91, and it was negative in every model.

### 9. Network loadings are bounded by `1/√n` (`NetworkLoadings.lean`)

Christensen and Golino's network loadings (the "BRM" loadings, `EGAnet::net.loads`' default)
take an item's within-community strength and divide it by the square root of the community's
total. They proposed .15, .25 and .35 as small, moderate and large, matched to factor loadings of
.40, .55 and .70.

* `sum_pc_lt` — in **any** Gaussian graphical model, the partial correlations inside any set
  `C` of nodes sum (over ordered pairs) to less than `|C|`. The proof is one line from positive
  definiteness: evaluate the precision matrix on the vector `1/√Kᵢᵢ` supported on `C`.
* `mean_brm_lt` — hence, in any community of `n` items whose internal edges are nonnegative, the
  **mean network loading is below `1/√n`**, whatever the data-generating model. This also holds
  for any larger denominator, such as EGAnet's, which adds cross-community strength.
  `mean_brm_lt_thresholds`: with at least 9, 17 or 45 items, the mean is below .35, .25 or .15.
* `SSModel.mean_brm_lt` — this applies to every cluster of every simple-structure factor model,
  since within-cluster edges are positive there.
* `brm_parallel`, `brm_parallel_lt` — one factor, `p` parallel items with `t = λ²/θ`: every
  network loading equals `√((p − 1)/p · t/(1 + (p − 1)t))`, which is below `1/√p` for every
  loading. With 10 items, factor loadings of .4 and .9 give network loadings of .25 and .31.

So the cut-offs cannot be read as fixed effect sizes. Whether a community's items reach
"large" depends mostly on how many items it has. With nine or more items, they cannot all
be large, however strong the factor.

### 10. Local dependence flips edges (`LocalDependence.lean`)

One factor with correlated residuals, `Σ = λλᵀ + D` (a CFA model with residual covariances).

* `Model.Sigma_inv` — `Σ⁻¹ = D⁻¹ − xxᵀ/(1 + λᵀx)` with *effective loadings* `x = D⁻¹λ`
  (Sherman–Morrison, checked entrywise).
* `Model.pcor_sign` — for items whose residual precision `(D⁻¹)ᵢⱼ` is zero, the edge has the
  sign of `xᵢxⱼ`.
* `doublet_edge_neg_iff` — a single residual covariance `ψ` between items `a` and `b`, with
  residual variances `θ`. For every other item `c`, the edge `a–c` is **negative iff
  `θ_b λ_a < ψ λ_b`**, i.e. once the residual correlation exceeds `√(θ_b/θ_a) · λ_a/λ_b`.
  `doublet_all_edges_neg`: then *every* edge from `a` to the rest of the network is negative.
  `doublet_b_edges_pos`: the edges from `b` stay positive, since both sides cannot flip at once.
* `example_flip` — standardized loadings .4 and .8 with residual covariance .19 (residual
  correlation about .35; the threshold is .33): the weaker item's edges to the others are
  negative.

All loadings and all item correlations are positive here. A single local dependence between a
weak and a strong indicator, which is common in practice and often left unmodeled, turns the weak
item's edges negative. The numerical check (`scripts/check_doublet.py`) found no exceptions to the
sign rule in about 100,000 edges.

### 11. EGA with factors of unequal size (`EGAUnequal.lean`)

Two factors with `n₁` and `n₂` items. All items of factor `k` are parallel (loading `lₖ`, unique
variance `θₖ`), and the signal sums are `Sₖ = nₖ lₖ²/θₖ`. The factor correlation is any `φ` with
`|φ| < 1`, of either sign.

* `uneq_identity`, `uneq_recover`, `uneq_fail` (any two-block graph): with within weights `a₁`,
  `a₂` and between weight `b`, the planted partition is the unique modularity maximizer iff
  `n₁n₂b² < (n₁ − 1)(n₂ − 1)a₁a₂`. If the inequality is reversed, a single community scores
  strictly higher. This is the geometric-mean version of `nb < (n − 1)a`. It follows from the
  standard criterion for when merging two communities raises modularity (Fortunato and
  Barthélemy, *PNAS* 2007), plus the fact that the within-block condition is implied here.
* `egaU_recover`, `egaU_fail`: the population partial-correlation network has exactly this form,
  and modularity recovers the two factors iff

  `n₁n₂φ² < (n₁ − 1)(n₂ − 1)(1 + S₁(1 − φ²))(1 + S₂(1 − φ²))`.

  With `n₁ = n₂` and `φ ≥ 0` this reduces to the condition in `EGAModularity`. The node factors
  cancel: the between/within ratio `b²/(a₁a₂)` depends only on `Φ⁻¹ + D`.
* `more_items_help`: adding items to either factor never breaks recovery. A small factor is
  easier to recover when the *other* factor is long.
* `balanced_best`: for a fixed number of equally good items, moving an item from the larger
  factor to the smaller one never breaks recovery. The proof rests on a polynomial identity
  whose cofactor has only positive coefficients.

Critical factor correlations (loadings .5 throughout):

| sizes | 3 + 3 | 3 + 6 | 3 + 12 | 6 + 6 | 4 + 8 | 3 + 9 | 2 + 10 |
|---|---|---|---|---|---|---|---|
| critical `φ` | .85 | .92 | .95 | .96 | .95 | .94 | .90 |

`scripts/check_ega_unequal.py` compares the criterion with exhaustive modularity maximization over
every partition in 400 random models (sizes 1–5, either sign of `φ`): no mismatches.

### 12. EGA with any number of factors of unequal size (`EGAManyFactors.lean`)

**Graphs.** Blocks of any sizes `n_b`, weight `κ_bc` between a node of block `b` and a node of block
`c`, no self-loops. `d_b` is the degree of a node in block `b`, `T` the total weight.

* `planted_iff` — the planted partition is the unique modularity maximizer among **all** partitions
  iff `κ_bc · T < d_b d_c` for every pair of blocks. Each condition says that merging that one pair
  does not help, so only merges of two blocks have to be checked.
* `within_of_between` — the reason: if no merge helps, then `T (n_b − 1) κ_bb ≥ n_b d_b²`, which
  rules out every split as well. (Sum the merge conditions of block `b` over all other blocks.)
* `singleton_never` — a factor with a single item is never recovered.

**Factor models.** `ega_iff` — the same criterion for the population partial-correlation network of
any number of factors with parallel items within factors: any sizes, any item quality per factor,
any positive-definite factor correlations. Here `κ_bc = |N_bc| w_b w_c` with `N = (Φ⁻¹ + D)⁻¹`.

### 13. Long scales merge other scales (`EGAManyFactors.lean`, `EGALongScale.lean`, `EGAAnyItems.lean`)

Three or more correlated factors. Fix every scale except one, and make that one longer.

* `eventually_breaks` — parallel items, common factor correlation `0 < φ < 1`: once one scale is long
  enough, merging any two **other** scales scores strictly higher than the true partition, even with
  infinite data.
  `long_scale_breaks` gives an explicit sufficient length.
* `long_scale_merges` — the same for **any** positive-definite factor correlation matrix. Factors `k`
  and `c` get merged unless factor `m` screens them off, that is, unless they are uncorrelated given
  factor `m` and the items of the remaining factors.
* `three_factors` — with three factors, the condition for failure is just `φ₀₁ ≠ φ₀₂ φ₁₂`
  (standardized): factors 0 and 1 have a nonzero partial correlation given the long factor 2. Item
  quality does not matter.
* `long_scale_merges_any`, `three_factors_any` — the same two results for **arbitrary loadings and
  unique variances**. The only requirement on the growing scale is that its items' signals `λ²/θ`
  stay between two positive constants.
* `merge_gain_any` — in any symmetric weighted graph, merging two blocks changes modularity (times
  `2m`) by twice the sum of the modularity-matrix entries between them.

With two factors the opposite holds: more items never hurt (`more_items_help`). Better measurement
of one construct can cost you the distinction between two others.

The critical lengths are ordinary scale lengths. Two short scales of `n` items, one long scale, equal
loadings, common correlation `φ`; the entry is the length of the long scale at which modularity first
prefers to merge the two short ones:

| loading, `φ` | n = 3 | n = 4 | n = 5 | n = 6 |
|---|---|---|---|---|
| .5, .3 | 12 | 22 | 34 | 48 |
| .5, .5 | 9 | 16 | 23 | 32 |
| .6, .5 | 12 | 20 | 31 | 45 |
| .7, .3 | 25 | 48 | 79 | 116 |
| .7, .5 | 16 | 29 | 47 | 68 |

These numbers are computed from the exact criterion (`scripts/check_ega_many.py`), not proved in
Lean. The same script compares the criterion with exhaustive modularity maximization in 3,000 random
block graphs and 1,500 random factor models: no mismatches.

The theorems are about the modularity objective. `scripts/check_ega_algorithms.py` runs the two
algorithms EGA uses on the population networks. For n = 3, 4 and 6 in each row above, Louvain and
Walktrap both stop returning the three factors at exactly the tabulated length, and both return the
two short scales merged.

**Finite samples.** `scripts/check_ega_finite_sample.py` simulates the usual EGA pipeline: graphical
lasso with EBIC selection, then Walktrap or Louvain (4 + 4 + x items, `φ = .5`, 40 replications per
cell). Share of replications that return the true factors / exactly the merged short scales:

| loading (critical x) | N | x | Walktrap | Louvain |
|---|---|---|---|---|
| .6 (20) | 5000 | 12 | 1.00 / 0.00 | 1.00 / 0.00 |
| .6 (20) | 5000 | 24 | 0.03 / 0.97 | 0.03 / 0.97 |
| .6 (20) | 500 | 24 | 0.50 / 0.47 | 0.05 / 0.07 |
| .7 (29) | 5000 | 33 | 0.03 / 0.97 | 0.03 / 0.97 |
| .7 (29) | 500 | 33 | 0.35 / 0.65 | 0.00 / 0.00 |

So regularization does not prevent the merge. In small samples Louvain also fails, but mostly in
other ways than this merge. Without regularization the merge sets in later than the population length
(at loading .7 and N = 5000, both algorithms still recover the factors at x = 33). This is a small
simulation of one design, not a systematic study.

`scripts/check_long_scale_any.py` tests the general theorem on random models with mixed loadings
(.3 to .9) and random factor correlations. The two short scales were merged in 60 of 60 generic
models by 3000 items on the long scale, and in 0 of 60 models with `φ₀₁ = φ₀₂ φ₁₂`.

**Closest prior work for sections 12 and 13.**

* Fortunato and Barthélemy (*PNAS* 2007) found the mechanism, the resolution limit: in a network with
  at least three modules, modularity can prefer to merge two of them once the total weight is large.
  Their networks are unweighted and general; there is no factor model.
* Good, de Montjoye and Clauset (*Phys. Rev. E* 81, 2010) state the merge criterion in the form used
  here (merge when the weight between two modules exceeds `d_i d_j / 2m`). They also show that some
  weighted networks have **no** resolution limit, namely when the weights between modules shrink as
  the network grows. So the failure proved here is not automatic for weighted networks. The
  screening-off exception is the case where the edges between the two factors do shrink to zero.
* Golino et al. (*Psychological Methods* 25, 2020,
  [doi:10.1037/met0000255](https://doi.org/10.1037/met0000255)), the main EGA simulation study, varied the number
  of items per factor (3, 4, 8, 12) as one setting shared by all factors of a condition. Scales of
  unequal length were not part of the design.
* **Not read:** Brusco, Steinley and Watts, "On maximization of the modularity index in network
  psychometrics" (*Behav. Res. Methods* 55, 2023), and Christensen, Garrido, Guerra-Peña and Golino,
  "Comparing community detection algorithms in psychometric networks" (*Behav. Res. Methods* 56,
  2024). The publisher's site was down when this was written. Judging by the titles, these are the
  likeliest places for an overlapping result.

### Caveats

* Sections 11 and 12, and the tables of critical lengths, assume parallel items within each factor.
  `EGAAnyItems` does not.
* All psychometric results are population results (exact partial correlations). Sampling
  error and regularization (e.g. EBICglasso) move estimated networks away from them.
* Loadings are positive. `FactorNetworks` assumes every entry of `N` is nonzero (the generic
  case; zero entries disconnect blocks).
* The graph-theoretic lemmas (`OneFactorNetwork` Part A, `BlockNet`, and the product-network
  lemmas of `Clustering`) only need edge weights of the form `uᵢuⱼ` (or `κ(b, c)·vᵢvⱼ`). Any
  network with that form, such as an Ising model with a rank-one interaction matrix, inherits the
  strength, closeness, betweenness and clustering results.

## Building

Requires Lean `v4.37.0-rc2` (see `lean-toolchain`); Mathlib is pinned in `lakefile.toml`.

```sh
lake exe cache get   # download prebuilt Mathlib
lake build           # checks every theorem; prints #print axioms reports
```

`scripts/` holds the numerical checks that preceded each formalization (brute force over all
partitions for the EGA results, random models for the centrality results) and the C search
that found the Conway constructions.
