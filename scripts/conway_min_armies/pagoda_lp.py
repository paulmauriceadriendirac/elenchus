# Best column-weighted pagoda bound g(x)*w^|y-r| on width W, target column c, row r:
# minimize (sum of k largest cell values) subject to pagoda constraints and g_c = 1.
import numpy as np, math, sys
from scipy.optimize import linprog
w = (math.sqrt(5) - 1) / 2
def bound(W, c, r, k, depth=40):
    cells = [(x, y) for x in range(W) for y in range(0, -depth, -1)]
    n = len(cells)
    # variables: g_0..g_{W-1}, t, s_1..s_n
    nv = W + 1 + n
    cost = np.zeros(nv); cost[W] = k; cost[W+1:] = 1
    A, b = [], []
    for i, (x, y) in enumerate(cells):          # s_i >= g_x w^d - t
        row = np.zeros(nv); row[x] = w ** (r - y); row[W] = -1; row[W+1+i] = -1
        A.append(row); b.append(0)
    for x in range(W - 2):                       # sideways jump inequalities
        row = np.zeros(nv); row[x+2] = 1; row[x] = -1; row[x+1] = -1; A.append(row); b.append(0)
        row = np.zeros(nv); row[x] = 1; row[x+2] = -1; row[x+1] = -1; A.append(row); b.append(0)
    Aeq = np.zeros((1, nv)); Aeq[0, c] = 1
    bounds = [(0, None)] * W + [(None, None)] + [(0, None)] * n
    res = linprog(cost, A_ub=np.array(A), b_ub=np.array(b), A_eq=Aeq, b_eq=[1], bounds=bounds, method="highs")
    return res.fun, res.x[:W]
for (W, r, k) in [(3, 3, 9), (4, 3, 9), (4, 3, 7), (5, 4, 20), (6, 4, 20), (7, 4, 20), (8, 4, 20), (9, 4, 20), (6, 4, 19)]:
    best = max((bound(W, c, r, k)[0], c) for c in range(W))
    worst_c = best[1]; val, g = bound(W, worst_c, r, k)
    print(f"W={W} row={r} k={k}: max over target columns of min bound = {best[0]:.5f} (column {worst_c}), g={np.round(g,4)}")
