import numpy as np, networkx as nx, itertools
rng = np.random.default_rng(1)
viol = {"product":0, "strength":0, "closeness":0, "betw_nontop":0, "betw_top":0}
trials = 2000
for trial in range(trials):
    p = rng.integers(3, 12)
    lam = rng.uniform(0.1, 0.95, p)          # standardized loadings
    theta = 1 - lam**2
    Sig = np.outer(lam, lam) + np.diag(theta)
    K = np.linalg.inv(Sig)
    pc = -K / np.sqrt(np.outer(np.diag(K), np.diag(K)))
    t = lam**2 / theta; S = t.sum()
    u = np.sqrt(t / (1 + S - t))
    off = ~np.eye(p, dtype=bool)
    if np.max(np.abs(pc - np.outer(u, u))[off]) > 1e-9: viol["product"] += 1
    G = nx.Graph()
    for i, j in itertools.combinations(range(p), 2):
        G.add_edge(i, j, weight=abs(pc[i, j]), dist=1/abs(pc[i, j]))
    strength = np.array([sum(abs(pc[i, j]) for j in range(p) if j != i) for i in range(p)])
    clo = nx.closeness_centrality(G, distance="dist")
    btw = nx.betweenness_centrality(G, weight="dist", normalized=False)
    order = np.argsort(lam)
    if not np.all(np.diff(strength[order]) > 0): viol["strength"] += 1
    c = np.array([clo[i] for i in range(p)])
    if not np.all(np.diff(c[order]) > 0): viol["closeness"] += 1
    M = int(np.argmax(lam))
    if any(btw[v] > 1e-12 for v in range(p) if v != M): viol["betw_nontop"] += 1
    pred = sum(1 for x, y in itertools.combinations([v for v in range(p) if v != M], 2) if u[x] + u[y] < u[M])
    if abs(btw[M] - pred) > 1e-9: viol["betw_top"] += 1
print("trials", trials, "violations", viol)
