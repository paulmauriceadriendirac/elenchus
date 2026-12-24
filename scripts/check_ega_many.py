"""Checks for EGAManyFactors.lean.

1. Random graphs with homogeneous blocks (2-4 blocks, sizes 1-3): the criterion
   kappa_bc * T < d_b * d_c for all b != c  against exhaustive modularity maximization.
2. Random factor models (parallel items within factors, random positive-definite factor
   correlations, 2-3 factors, sizes 2-4): the same comparison on the population network.
3. Three factors with a common correlation: the length of the third scale at which merging the two
   short scales first beats the true partition.
"""
import numpy as np

rng = np.random.default_rng(1)


def partitions(n):
    def rec(p, m):
        if len(p) == n:
            yield tuple(p); return
        for c in range(m + 1):
            yield from rec(p + [c], max(m, c + 1))
    return np.array(list(rec([], 0)))


P = {n: partitions(n) for n in range(3, 11)}


def recovered(W, blk):
    d = W.sum(1); B = W - np.outer(d, d) / d.sum(); L = P[len(W)]
    E = sum(B[i, j] * (L[:, i] == L[:, j]) for i in range(len(W)) for j in range(len(W)))
    first = {}; planted = np.array([first.setdefault(x, len(first)) for x in blk])
    k = np.flatnonzero((L == planted).all(1))[0]
    return E[k] > np.delete(E, k).max() + 1e-12


def criterion(W, blk):
    f = [int(np.flatnonzero(blk == k)[0]) for k in range(blk.max() + 1)]
    d = W.sum(1)[f]; T = W.sum()
    return min(d[a] * d[b] - W[f[a], f[b]] * T for a in range(len(f)) for b in range(a))


def network(n, lam, Phi):
    blk = np.repeat(np.arange(len(n)), n); L = np.asarray(lam)[blk]
    S = np.outer(L, L) * Phi[np.ix_(blk, blk)]; np.fill_diagonal(S, 1)
    K = np.linalg.inv(S); s = 1 / np.sqrt(np.diag(K))
    W = np.abs(K * np.outer(s, s)); np.fill_diagonal(W, 0)
    return W, blk


count = rec = bad = 0
while count < 3000:
    K = rng.integers(2, 5); n = rng.integers(1, 4, size=K)
    if not 3 <= n.sum() <= 9:
        continue
    k = rng.exponential(size=(K, K)) * rng.choice([.1, .3, 1.]); k = (k + k.T) / 2
    np.fill_diagonal(k, rng.exponential(size=K) + .05)
    blk = np.repeat(np.arange(K), n); W = k[np.ix_(blk, blk)]; np.fill_diagonal(W, 0)
    r = recovered(W, blk); count += 1; rec += r; bad += r != (criterion(W, blk) > 0)
print(f"1. graphs: {count}, recovered {rec}, mismatches {bad}")

count = rec = bad = 0
while count < 1500:
    K = rng.integers(2, 4); n = rng.integers(2, 5, size=K)
    if n.sum() > 10:
        continue
    A = rng.normal(size=(K, K + 1)) + rng.uniform(0, 3); C = A @ A.T
    s = 1 / np.sqrt(np.diag(C)); Phi = C * np.outer(s, s)
    W, blk = network(n, rng.uniform(.3, .9, size=K), Phi)
    r = recovered(W, blk); count += 1; rec += r; bad += r != (criterion(W, blk) > 0)
print(f"2. factor models: {count}, recovered {rec}, mismatches {bad}")

print("3. critical length of the third scale (two short scales of n items, equal loadings)")
print("   loading  phi " + "".join(f"   n={a}" for a in (3, 4, 5, 6)))
for lam, phi in [(.5, .3), (.5, .5), (.6, .3), (.6, .5), (.7, .3), (.7, .5), (.8, .3), (.8, .5)]:
    Phi = np.full((3, 3), phi); np.fill_diagonal(Phi, 1); out = []
    for a in (3, 4, 5, 6):
        out.append(next(x for x in range(a, 2000) if criterion(*network([a, a, x], [lam] * 3, Phi)) < 0))
    print(f"   {lam:7.1f} {phi:4.1f} " + "".join(f"{x:6d}" for x in out))
