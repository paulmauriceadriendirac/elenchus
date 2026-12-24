"""Random check of `three_factors_any` (EGAAnyItems.lean): mixed loadings, random factor correlations.

Scales 0 and 1 have 3-6 items with loadings uniform on .3-.9; scale 2 grows, with loadings from the
same range.  Reported: how often merging factors 0 and 1 beats the true partition by 3000 items on
scale 2, for generic correlations and for the exceptional case phi01 = phi02 * phi12.
"""
import numpy as np

rng = np.random.default_rng(7)
SIZES = [6, 10, 15, 25, 40, 70, 120, 200, 350, 600, 1000, 1700, 3000]


def merge_gain(n, lam, Phi):
    blk = np.repeat(np.arange(3), n)
    S = np.outer(lam, lam) * Phi[np.ix_(blk, blk)]; np.fill_diagonal(S, 1)
    K = np.linalg.inv(S); s = 1 / np.sqrt(np.diag(K))
    W = np.abs(K * np.outer(s, s)); np.fill_diagonal(W, 0); d = W.sum(1)
    a, b = blk == 0, blk == 1
    return W[np.ix_(a, b)].sum() - d[a].sum() * d[b].sum() / d.sum()


def run(exceptional, models=60):
    first = []
    while len(first) < models:
        b, c = rng.uniform(-.8, .8, size=2)
        a = b * c if exceptional else rng.uniform(-.8, .8)
        Phi = np.array([[1, a, b], [a, 1, c], [b, c, 1.]])
        if np.linalg.eigvalsh(Phi)[0] < .05 or (not exceptional and abs(a - b * c) < .1):
            continue
        n0, n1 = rng.integers(3, 7, size=2)
        head = rng.uniform(.3, .9, size=n0 + n1); tail = rng.uniform(.3, .9, size=SIZES[-1])
        first.append(next((x for x in SIZES if merge_gain([n0, n1, x],
                     np.concatenate([head, tail[:x]]), Phi) > 0), None))
    return first


for name, exc in (("generic (|phi01 - phi02 phi12| >= .1)", False), ("phi01 = phi02 phi12", True)):
    f = run(exc); hit = [x for x in f if x]
    print(f"{name}: merged in {len(hit)} of {len(f)} models"
          + (f"; median first size on the grid {int(np.median(hit))}" if hit else ""))
