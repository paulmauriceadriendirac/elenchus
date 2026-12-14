import numpy as np, networkx as nx, itertools
rng = np.random.default_rng(7)
viol = dict(blockprod=0, kappa_lt1=0, within_strength=0, bridge=0, betw_nontop=0, kappa_lt_phi=0)
trials = 1500
for trial in range(trials):
    K_f = rng.integers(2, 5)
    sizes = rng.integers(2, 6, K_f)
    f = np.repeat(np.arange(K_f), sizes); p = len(f)
    lam = rng.uniform(0.2, 0.95, p); theta = 1 - lam**2
    A = rng.normal(size=(K_f, K_f)); Phi = A @ A.T + 0.3*np.eye(K_f)
    d = np.sqrt(np.diag(Phi)); Phi = Phi/np.outer(d, d)            # random factor correlation matrix
    L = np.zeros((p, K_f)); L[np.arange(p), f] = lam
    Sig = L @ Phi @ L.T + np.diag(theta)
    Kp = np.linalg.inv(Sig); pc = -Kp/np.sqrt(np.outer(np.diag(Kp), np.diag(Kp)))
    t = lam**2/theta
    D = np.diag([t[f == b].sum() for b in range(K_f)])
    N = np.linalg.inv(np.linalg.inv(Phi) + D)
    kap = N/np.sqrt(np.outer(np.diag(N), np.diag(N)))
    v = np.sqrt(np.diag(N)[f]*t/(1 - np.diag(N)[f]*t))
    pred = kap[np.ix_(f, f)]*np.outer(v, v)
    off = ~np.eye(p, dtype=bool)
    if np.max(np.abs(pc - pred)[off]) > 1e-9: viol["blockprod"] += 1
    if K_f >= 2 and np.max(np.abs(kap[~np.eye(K_f, dtype=bool)])) >= 1: viol["kappa_lt1"] += 1
    if K_f == 2 and abs(kap[0, 1]) > abs(Phi[0, 1]) + 1e-12: viol["kappa_lt_phi"] += 1
    W = np.abs(pc)*off
    strength = W.sum(1)
    bridge = np.array([W[i, f != f[i]].sum() for i in range(p)])
    for b in range(K_f):
        idx = np.where(f == b)[0]; o = idx[np.argsort(lam[idx])]
        if p >= 3 and not np.all(np.diff(strength[o]) > 0): viol["within_strength"] += 1
        if not np.all(np.diff(bridge[o]) > 0): viol["bridge"] += 1
    G = nx.Graph()
    for i, j in itertools.combinations(range(p), 2):
        if abs(pc[i, j]) > 1e-14: G.add_edge(i, j, dist=1/abs(pc[i, j]))
    btw = nx.betweenness_centrality(G, weight="dist", normalized=False)
    tops = {np.where(f == b)[0][np.argmax(lam[f == b])] for b in range(K_f)}
    if any(btw.get(i, 0) > 1e-12 for i in range(p) if i not in tops): viol["betw_nontop"] += 1
print("trials", trials, viol)
