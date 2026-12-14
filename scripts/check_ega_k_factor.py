import numpy as np, itertools, sys
sys.setrecursionlimit(10000)
def partitions(seq):
    if not seq: yield []; return
    first, rest = seq[0], seq[1:]
    for p in partitions(rest):
        for k in range(len(p)):
            yield p[:k] + [[first] + p[k]] + p[k+1:]
        yield [[first]] + p
def Q(W, part, k, L2):
    return sum(W[np.ix_(c, c)].sum() - k[c].sum()**2/L2 for c in part)/L2
rng = np.random.default_rng(11)
mism = tested = 0
for K, n in ((3, 2), (3, 3), (4, 2)):
    p = K*n; parts = list(partitions(list(range(p))))
    truth = sorted(sorted(range(f*n, (f+1)*n)) for f in range(K))
    for _ in range(40):
        lam = rng.uniform(0.2, 0.9); phi = rng.uniform(0.02, 0.98); th = 1-lam**2
        L = np.zeros((p, K))
        for f in range(K): L[f*n:(f+1)*n, f] = lam
        Phi = (1-phi)*np.eye(K) + phi*np.ones((K, K))
        S = L @ Phi @ L.T + th*np.eye(p)
        Kp = np.linalg.inv(S); pc = -Kp/np.sqrt(np.outer(np.diag(Kp), np.diag(Kp)))
        W = np.abs(pc); np.fill_diagonal(W, 0); k = W.sum(1); L2 = W.sum()
        qs = np.array([Q(W, pt, k, L2) for pt in parts]); best = qs.max()
        winners = [sorted(sorted(c) for c in pt) for pt, q in zip(parts, qs) if q > best-1e-12]
        t = lam**2/th
        kap = phi/(1 + n*t*(1-phi)*(1+(K-1)*phi))
        assert abs(W[0, n]/W[0, 1] - kap) < 1e-9, (W[0, n]/W[0, 1], kap)
        pred = n*kap < n-1
        got = winners == [truth]
        tested += 1
        if pred != got:
            mism += 1; print("MISMATCH", K, n, lam, phi, n*kap, n-1, winners[:1])
print("tested", tested, "mismatches", mism)
