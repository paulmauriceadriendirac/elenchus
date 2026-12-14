# One-factor networks: Onnela and Zhang weighted clustering vs loadings (qgraph definitions).
import numpy as np
rng = np.random.default_rng(7)
def net(lam, th):
    S = np.outer(lam, lam) + np.diag(th); K = np.linalg.inv(S); d = np.sqrt(np.diag(K))
    W = np.abs(-K/np.outer(d, d)); np.fill_diagonal(W, 0); return W
def onnela(W):
    Wn = W / W.max(); C3 = np.cbrt(Wn); T = np.diag(C3 @ C3 @ C3); k = (W > 0).sum(1)
    return T / (k*(k-1))
def zhang(W):
    Wn = W / W.max(); num = np.diag(Wn @ Wn @ Wn); s = Wn.sum(1); den = s**2 - (Wn**2).sum(1)
    return num / den
res = {"onnela_viol": 0, "zhang_same": 0, "zhang_rev": 0, "top2_rev": 0, "top2": 0, "pairs": 0}
for _ in range(4000):
    p = rng.integers(4, 13); lam = rng.uniform(0.3, 0.9, p); th = 1 - lam**2
    W = net(lam, th); O = onnela(W); Z = zhang(W)
    for i in range(p):
        for j in range(p):
            if lam[i] > lam[j]:
                res["pairs"] += 1
                if not O[i] > O[j]: res["onnela_viol"] += 1
                if Z[i] > Z[j]: res["zhang_same"] += 1
                else: res["zhang_rev"] += 1
    o = np.argsort(-lam); res["top2"] += 1
    if Z[o[0]] < Z[o[1]]: res["top2_rev"] += 1
print(res)
# Spearman correlation between loadings and Zhang clustering, typical values
from scipy.stats import spearmanr
rs = []
for _ in range(2000):
    p = rng.integers(6, 16); lam = rng.uniform(0.3, 0.9, p); W = net(lam, 1 - lam**2)
    rs.append(spearmanr(lam, zhang(W))[0])
print("median Spearman(loading, Zhang) =", np.median(rs), " share negative:", np.mean(np.array(rs) < 0))

# Sufficient condition: u_i > u_j and u_k^2 <= 2 u_i u_j for all other k  =>  Zhang_i < Zhang_j
def uvec(lam, th):
    t = lam**2/th; S = t.sum(); return np.sqrt(t/(1 + S - t))
viol = 0; covered = 0; normal_order_examples = 0
for _ in range(4000):
    p = rng.integers(3, 13); lam = rng.uniform(0.15, 0.95, p); th = 1 - lam**2
    W = net(lam, th); Z = zhang(W); u = uvec(lam, th)
    assert np.allclose(W[~np.eye(p, dtype=bool)], np.outer(u, u)[~np.eye(p, dtype=bool)])
    for i in range(p):
        for j in range(p):
            if u[i] > u[j]:
                R = [k for k in range(p) if k not in (i, j)]
                if np.max(u[R]**2) <= 2*u[i]*u[j]:
                    covered += 1
                    if not Z[i] < Z[j]: viol += 1
                elif Z[i] > Z[j]: normal_order_examples += 1
print(f"sufficient condition: {viol} violations among {covered} covered pairs; uncovered pairs in loading order: {normal_order_examples}")
