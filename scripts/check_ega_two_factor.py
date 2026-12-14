import numpy as np, itertools
def partitions(seq):
    if not seq: yield []; return
    first, rest = seq[0], seq[1:]
    for p in partitions(rest):
        for k in range(len(p)):
            yield p[:k] + [[first] + p[k]] + p[k+1:]
        yield [[first]] + p
def modularity(W, part):
    k = W.sum(1); L2 = W.sum()
    return sum(W[np.ix_(c, c)].sum() - k[c].sum()**2 / L2 for c in part) / L2
rng = np.random.default_rng(3)
mism = 0; tested = 0
for n in (2, 3, 4):
    nodes = list(range(2*n)); parts = list(partitions(nodes))
    truth = sorted([sorted(range(n)), sorted(range(n, 2*n))])
    for _ in range(60 if n < 4 else 25):
        lam = rng.uniform(0.2, 0.9); phi = rng.uniform(0.05, 0.98)
        th = 1 - lam**2
        L = np.zeros((2*n, 2)); L[:n, 0] = lam; L[n:, 1] = lam
        Phi = np.array([[1, phi], [phi, 1]])
        S = L @ Phi @ L.T + th*np.eye(2*n)
        K = np.linalg.inv(S); pc = -K/np.sqrt(np.outer(np.diag(K), np.diag(K)))
        W = np.abs(pc); np.fill_diagonal(W, 0)
        qs = [modularity(W, p) for p in parts]
        best = max(qs)
        winners = [sorted(sorted(c) for c in p) for p, q in zip(parts, qs) if q > best - 1e-12]
        t = lam**2/th; kap = phi/(1 + n*t*(1 - phi**2))
        pred_truth_unique = kap < (n-1)/n
        got_truth_unique = (winners == [truth])
        tested += 1
        if pred_truth_unique != got_truth_unique:
            mism += 1; print("MISMATCH", n, lam, phi, kap, winners[:2])
        ratio = W[0, n]/W[0, 1]
        assert abs(ratio - kap) < 1e-9, (ratio, kap)
print("tested", tested, "mismatches", mism)
