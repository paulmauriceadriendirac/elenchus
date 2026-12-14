"""Brute-force check of EGAUnequal.lean: for random two-factor models with unequal sizes and
item quality (factor correlation of either sign), compare the closed-form criterion
n1 n2 phi^2 < (n1-1)(n2-1)(1+S1(1-phi^2))(1+S2(1-phi^2)) with exhaustive modularity
maximization over all partitions of the population partial-correlation network."""
import numpy as np
from ega_unequal_lib import network, modQ, all_partitions

rng = np.random.default_rng(7)
bad = cases = 0
for trial in range(400):
    n1, n2 = rng.integers(1, 6, size=2)
    if n1 + n2 > 10:
        continue
    lam = rng.uniform(.2, .95, size=2); th = rng.uniform(.1, 1.5, size=2)
    phi = rng.uniform(-.98, .98)
    W, blk = network([n1, n2], lam, th, np.array([[1, phi], [phi, 1]]))
    S = [n1 * lam[0]**2 / th[0], n2 * lam[1]**2 / th[1]]
    lhs = n1 * n2 * phi**2
    rhs = (n1 - 1) * (n2 - 1) * (1 + S[0] * (1 - phi**2)) * (1 + S[1] * (1 - phi**2))
    same = lambda c: (c[:, None] == c[None, :])
    planted = modQ(W, blk)
    others = [modQ(W, c) for c in all_partitions(len(W)) if not (same(c) == same(blk)).all()]
    unique = planted > max(others) + 1e-12
    single_better = modQ(W, np.zeros(len(W), int)) > planted
    cases += 1
    if (lhs < rhs) != unique or (lhs > rhs and not single_better):
        bad += 1
        print("mismatch", n1, n2, phi, lhs, rhs)
print(cases, "models,", bad, "mismatches")
