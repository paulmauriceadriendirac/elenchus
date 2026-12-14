# BRM network loadings (Christensen & Golino 2021; EGAnet net.loads "BRM"):
# unstandardized = within-community absolute strength; standardized = s_i / sqrt(sum_k s_k).
import numpy as np
rng = np.random.default_rng(3)
def pcor(S):
    K = np.linalg.inv(S); d = np.sqrt(np.diag(K)); P = -K/np.outer(d, d); np.fill_diagonal(P, 0); return P
def brm(P, idx):
    A = np.abs(P[np.ix_(idx, idx)]); s = A.sum(1); return s/np.sqrt(s.sum())
worst = 0; worst_cfg = None
for _ in range(20000):
    p = rng.integers(3, 16)
    lam = rng.uniform(0.05, 0.98, p) if rng.random() < 0.5 else np.clip(rng.normal(0.6, 0.25, p), 0.02, 0.99)
    S = np.outer(lam, lam) + np.diag(1 - lam**2)
    L = brm(pcor(S), np.arange(p))
    r = L.max()*np.sqrt(p)
    if r > worst: worst, worst_cfg = r, (p, np.round(lam, 3))
print("one-factor: max over models of max_i L_i * sqrt(p) =", round(worst, 5), worst_cfg)
# multi-factor simple structure, within-community loadings
worst = 0
for _ in range(5000):
    K = rng.integers(2, 5); ns = rng.integers(2, 7, K); blk = np.repeat(np.arange(K), ns); p = len(blk)
    while True:
        G = rng.normal(size=(K, K+2)); C = G@G.T; s = np.sqrt(np.diag(C)); Phi = C/np.outer(s, s)
        if np.linalg.eigvalsh(Phi).min() > 0.05: break
    lam = rng.uniform(0.2, 0.95, p); Lm = np.zeros((p, K)); Lm[np.arange(p), blk] = lam
    S = Lm@Phi@Lm.T; S = S + np.diag(1 - np.diag(S))
    P = pcor(S)
    for b in range(K):
        idx = np.where(blk == b)[0]; L = brm(P, idx)
        worst = max(worst, L.max()*np.sqrt(len(idx)))
print("multi-factor communities: max of max_i L_i * sqrt(n_b) =", round(worst, 5))
# parallel items: L as a function of loading
for p in (5, 10, 20):
    row = []
    for l in (0.3, 0.5, 0.7, 0.9):
        lam = np.full(p, l); S = np.outer(lam, lam) + np.diag(1 - lam**2)
        row.append(round(brm(pcor(S), np.arange(p))[0], 3))
    print(f"parallel p={p}: L at loadings .3/.5/.7/.9 =", row, " 1/sqrt(p) =", round(1/np.sqrt(p), 3))
