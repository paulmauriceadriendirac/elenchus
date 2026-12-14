import ConwayStripMin

/-!
# Conway's Soldiers on narrow boards: the smallest armies

On the board of width `w` the highest reachable row is `1, 1, 3, 3, 4, 4, …`
(`strip_soldiers`). This file determines the smallest army that reaches that row, for
`w ≤ 8` (`min_army_table`):

| width          | 1 | 2 | 3  | 4  | 5  | 6  | 7  | 8  |
|----------------|---|---|----|----|----|----|----|----|
| highest row    | 1 | 1 | 3  | 3  | 4  | 4  | 4  | 4  |
| smallest army  | 2 | 2 | 10 | 10 | 21 | 21 | 20 | 20 |

On the unbounded board the numbers are 8 for row 3 and 20 for row 4. Widths 5 and 6 cost one
extra soldier. Width 7 is the narrowest board that allows 20.

Lower bounds use *separable pagoda functions* `g(x) · ω^{|y − r|}`: Conway's weight is the case
`g(x) = ω^{|x − c|}`, and on a strip any nonnegative `g` with `g(x+2) ≤ g(x) + g(x+1)` and
`g(x) ≤ g(x+2) + g(x+1)` works (`PagodaW`). For each target column one such function (found by
linear programming) gives every set of `k` cells total value `< 1` (`cells_bound_top`, a threshold
argument over the top cells of each column). Conway's weight suffices except for the inner columns
of widths 6, 7 and 8: on widths 7 and 8 the 19 best cells weigh *exactly* 1 under Conway's weight,
and the column weights `(0, ½, ½, 1, ½, ½, 0)` and `(0, ω, ω², 1, ω, ω², ω³, ω⁴)` finish the job.
Upper bounds are explicit plays, checked move by move.
-/

open Finset

set_option linter.unusedSectionVars false
set_option linter.unusedSimpArgs false
set_option linter.deprecated false
set_option linter.unusedVariables false
set_option linter.unusedTactic false
set_option linter.unreachableTactic false
set_option linter.unnecessarySeqFocus false
set_option maxHeartbeats 4000000

namespace ConwaySoldiers

/-! ## Precise bounds on `ω` (Fibonacci ratios `F₃₀/F₃₁ < ω < F₃₁/F₃₂`) -/

lemma ω_lo : (832040 : ℝ) / 1346269 < ω := by
  have h := sqrt5_sq; have h0 := Real.sqrt_nonneg 5
  unfold ω; nlinarith

lemma ω_hi : ω < (1346269 : ℝ) / 2178309 := by
  have h := sqrt5_sq; have h0 := Real.sqrt_nonneg 5
  unfold ω; nlinarith

/-! Powers of `ω` as linear forms `a + bω`. -/
