import numpy as np
rng = np.random.default_rng(5)
viol_formula = viol_sign = 0; neg_models = 0; trials = 3000; neg_edges_total = 0
example = None
for trial in range(trials):
    K = rng.integers(2, 5); sizes = rng.integers(2, 6, K)
    f = np.repeat(np.arange(K), sizes); p = len(f)
    g = rng.uniform(0.1, 0.8, p); h = rng.uniform(0.1, 0.8, p)
    ok = g**2 + h**2 < 0.95
    g = np.where(ok, g, g*0.6); h = np.where(ok, h, h*0.6)
    th = 1 - g**2 - h**2
    H = np.zeros((p, K)); H[np.arange(p), f] = h
    Sig = np.outer(g, g) + H @ H.T + np.diag(th)
    Kp = np.linalg.inv(Sig); pc = -Kp/np.sqrt(np.outer(np.diag(Kp), np.diag(Kp)))
    Delta = np.array([1 + (h[f == b]**2/th[f == b]).sum() for b in range(K)])
    u = np.array([(g[f == b]*h[f == b]/th[f == b]).sum() for b in range(K)])
    r = u/Delta
    S = 1 + (g**2/th).sum() - (u**2/Delta).sum()
    v = g - h*r[f]
    same = f[:, None] == f[None, :]
    Kpred = np.diag(1/th) - (np.outer(v, v)/S + same*np.outer(h, h)/Delta[f][:, None])/np.outer(th, th)
    if np.max(np.abs(Kpred - Kp)) > 1e-9: viol_formula += 1
    off = ~same
    if np.any(np.sign(pc[off]) != np.sign(np.outer(v, v)[off])): viol_sign += 1
    nneg = int((pc[off] < -1e-12).sum()//2)
    if nneg > 0:
        neg_models += 1; neg_edges_total += nneg
        if example is None and p <= 8: example = (f, g.round(2), h.round(2), v.round(3), pc.round(3))
print(f"trials {trials}: K-formula violations {viol_formula}, sign-rule violations {viol_sign}")
print(f"models with negative between-community edges: {neg_models} ({100*neg_models/trials:.1f}%)")
if example:
    f, g, h, v, pc = example
    print("example: community", f, "\n g", g, "\n h", h, "\n v", v)
    print(pc)
