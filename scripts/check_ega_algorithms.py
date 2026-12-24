"""Do the algorithms EGA uses show the failure proved in EGALongScale.lean?

Population partial-correlation networks (no sampling error, no regularization) of three factors
with common correlation phi; scales of n, n and x items.  For each x, run Louvain and Walktrap
(4 steps, best cut by modularity) from python-igraph.  Reported: the length x at which modularity
itself first prefers merging the two short scales, and the shortest x <= 120 from which each
algorithm fails to return the three factors for every longer x tested.
"""
import random
import igraph as ig
import numpy as np

random.seed(1); np.random.seed(1)
MAX = 120


def network(n, lam, phi):
    blk = np.repeat(np.arange(3), n)
    S = lam ** 2 * np.where(blk[:, None] == blk, 1, phi); np.fill_diagonal(S, 1)
    K = np.linalg.inv(S); s = 1 / np.sqrt(np.diag(K))
    W = np.abs(K * np.outer(s, s)); W = (W + W.T) / 2; np.fill_diagonal(W, 0)
    return W, blk


def same(a, b):
    return len(set(zip(a, b))) == len(set(a)) == len(set(b))


def outcome(labels, blk):
    if same(labels, blk): return "3 factors"
    if same(labels, np.where(blk == 1, 0, blk)): return "short scales merged"
    return "other"


print("loading phi  n | modularity  Louvain  Walktrap | returned at the longest scale tested")
for lam, phi in [(.5, .3), (.5, .5), (.6, .5), (.7, .3), (.7, .5)]:
    for n in (3, 4, 6):
        crit = None; res = {"L": [], "W": []}
        for x in range(n, MAX + 1):
            W, blk = network([n, n, x], lam, phi)
            merged = np.where(blk == 1, 0, blk)
            d = W.sum(1); B = W - np.outer(d, d) / d.sum()
            Q = lambda l: B[np.equal.outer(l, l)].sum()
            if crit is None and Q(merged) > Q(blk): crit = x
            g = ig.Graph.Weighted_Adjacency(W.tolist(), mode="undirected", loops=False)
            res["L"].append(outcome(g.community_multilevel(weights="weight").membership, blk))
            res["W"].append(outcome(g.community_walktrap(weights="weight", steps=4).as_clustering().membership, blk))
        first = {}
        for a, r in res.items():
            ok = [i for i, o in enumerate(r) if o == "3 factors"]
            f = n + (ok[-1] + 1 if ok else 0)
            first[a] = f if f <= MAX else f">{MAX}"
        c = crit if crit else f">{MAX}"
        print(f"{lam:6.1f} {phi:4.1f} {n:2d} | {c!s:>10} {first['L']!s:>8} {first['W']!s:>9} | "
              f"Louvain: {res['L'][-1]}; Walktrap: {res['W'][-1]}")
