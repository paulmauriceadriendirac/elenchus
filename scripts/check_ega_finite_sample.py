"""Finite samples and regularization: does the long-scale failure survive EGA's actual pipeline?

Three factors, loadings lam, common correlation phi, scales of 4, 4 and x items.  Draw N normal
observations, estimate the network by graphical lasso with EBIC selection (gamma = .5, 30 penalties
from lambda_max to lambda_max / 10), take absolute partial correlations, and run Walktrap (4 steps)
and Louvain.  For comparison, the same with the unregularized sample partial correlations.
Entries: share of replications that return the three true factors / share that return exactly
"two short scales merged".
"""
import random
import sys
import warnings
from multiprocessing import Pool
import igraph as ig
import numpy as np
from sklearn.covariance import graphical_lasso

warnings.filterwarnings("ignore")
REPS = 40


def absp(K):
    s = 1 / np.sqrt(np.diag(K)); W = np.abs(K * np.outer(s, s)); W = (W + W.T) / 2
    np.fill_diagonal(W, 0); W[W < 1e-8] = 0
    return W


def ebic_glasso(R, N, gamma=.5):
    p = len(R); lmax = np.abs(R - np.eye(p)).max(); best = (np.inf, None)
    for lam in np.geomspace(lmax, lmax / 10, 30):
        try:
            _, K = graphical_lasso(R, alpha=lam, max_iter=200, tol=1e-3)
        except FloatingPointError:
            continue
        E = (np.abs(K[np.triu_indices(p, 1)]) > 1e-8).sum()
        ll = N / 2 * (np.linalg.slogdet(K)[1] - np.trace(R @ K))
        e = -2 * ll + E * np.log(N) + 4 * E * gamma * np.log(p)
        if e < best[0]:
            best = (e, K)
    return best[1]


def same(a, b): return len(set(zip(a, b))) == len(set(a)) == len(set(b))


def one(args):
    lam, phi, x, N, seed = args
    rng = np.random.default_rng(seed); random.seed(seed)
    blk = np.repeat(np.arange(3), [4, 4, x]); merged = np.where(blk == 1, 0, blk)
    F = rng.multivariate_normal(np.zeros(3), np.where(np.eye(3) > 0, 1, phi), size=N)
    X = lam * F[:, blk] + np.sqrt(1 - lam ** 2) * rng.normal(size=(N, len(blk)))
    R = np.corrcoef(X.T); out = []
    for W in (absp(ebic_glasso(R, N)), absp(np.linalg.inv(R))):
        g = ig.Graph.Weighted_Adjacency(W.tolist(), mode="undirected", loops=False)
        for lab in (g.community_walktrap(weights="weight", steps=4).as_clustering().membership,
                    g.community_multilevel(weights="weight").membership):
            out += [same(lab, blk), same(lab, merged)]
    return out


if __name__ == "__main__":
    print(f"4 + 4 + x items, {REPS} replications.  true / short scales merged")
    print(" lam phi    N   x | glasso Walktrap  glasso Louvain | raw Walktrap     raw Louvain")
    with Pool(2) as pool:
        for lam, phi, crit in [(.6, .5, 20), (.7, .5, 29)]:
            print(f"   (population critical length x = {crit})")
            for N in (500, 5000):
                for x in (4, 12, crit + 4, 2 * crit):
                    r = np.mean(pool.map(one, [(lam, phi, x, N, 1000 * x + i) for i in range(REPS)]), 0)
                    c = [f"{r[2*i]:.2f} / {r[2*i+1]:.2f}" for i in range(4)]
                    print(f"{lam:4.1f} {phi:3.1f} {N:5d} {x:3d} | {c[0]:>15} {c[1]:>15} | {c[2]:>12} {c[3]:>15}")
                    sys.stdout.flush()
