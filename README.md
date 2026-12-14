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
| `ConwayStripMin.lean` | On the 3-wide board, the smallest army reaching row 3 has exactly 10 soldiers | New as far as found |
| `NetworkCentrality.lean` | Exact centrality in the partial-correlation network of a one-factor model | Product form known; centrality results new as far as found |
| `FactorNetworks.lean` | Correlated-factor (simple-structure) models: block-product networks, centrality, bridge strength, betweenness | New as far as found |
| `EGAModularity.lean` | Exact population boundary for modularity-based EGA with two correlated factors | Modularity half standard; factor-model link new as far as found |
| `EGAMultiFactor.lean` | The same boundary for `K` equicorrelated factors | New as far as found |
| `Bifactor.lean` | Exact sign rule for between-group partial correlations in bifactor models; higher-order g models have only positive bridges | New as far as found |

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

### Caveats

* All psychometric results are population results (exact partial correlations). Sampling
  error and regularization (e.g. EBICglasso) move estimated networks away from them.
* Loadings are positive. `FactorNetworks` assumes every entry of `N` is nonzero (the generic
  case; zero entries disconnect blocks).

## Building

Requires Lean `v4.37.0-rc2` (see `lean-toolchain`); Mathlib is pinned in `lakefile.toml`.

```sh
lake exe cache get   # download prebuilt Mathlib
lake build           # checks every theorem; prints #print axioms reports
```

`scripts/` holds the numerical checks that preceded each formalization (brute force over all
partitions for the EGA results, random models for the centrality results) and the C search
that found the Conway constructions.
