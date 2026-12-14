"""Why the 20-soldier bound for level 4 (hence for strips of width >= 9) is NOT formalized.

Conway's weight gives the 19 best cells of the half-plane total weight exactly 1 against a
target on row 4, so it cannot exclude 19 soldiers.  This script asks whether *any* pagoda
function does better.  A pagoda function must be
  (a) nonnegative -- otherwise an occupied target does not imply value >= Q(target), and
  (b) non-increasing under every jump.
Because a 19-soldier army that reaches the target must keep Conway's weight at exactly 1, every
one of its jumps is strictly toward the target (equality in w^(k+2) + w^(k+1) = w^k holds only
there), and the army must be one of the 84 zero-slack configurations: the 16 cells of the
half-plane within distance 7 of the target, plus 3 of the 9 at distance 8.  So it is enough to
ask for a nonnegative Q, non-increasing under distance-reducing jumps only, with every one of
those 84 armies worth less than the target.  That is a linear program.

Result: its optimum is exactly 1.  No pagoda function separates, even under this weakest
possible jump condition, so the pagoda method is tight at 19 and some exhaustive argument is
needed -- which is how the published bound was obtained (Bell, Hirschberg and Guerrero-Garcia
2007 solve an integer program).  Dropping nonnegativity makes the LP separate easily, but such a
Q is not a valid bound.
"""
import itertools
import numpy as np
from scipy.optimize import linprog

T = (0, 4)
dist = lambda p: abs(p[0] - T[0]) + abs(p[1] - T[1])
RADIUS = 8
cells = [(x, y) for x in range(-RADIUS, RADIUS + 1)
         for y in range(4 - RADIUS, 4 + RADIUS + 1) if dist((x, y)) <= RADIUS]
idx = {c: i for i, c in enumerate(cells)}
dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]

# Jumps that strictly reduce the distance to the target: a -> c over b, with d(a) = d(c) + 2.
jumps = []
for c in cells:
    for v in dirs:
        b = (c[0] - v[0], c[1] - v[1]); a = (c[0] - 2 * v[0], c[1] - 2 * v[1])
        if dist(b) == dist(c) + 1 and dist(a) == dist(c) + 2:
            jumps.append((a, b, c))

core = [p for p in cells if p[1] <= 0 and dist(p) <= 7]     # 16 cells
ring = [p for p in cells if p[1] <= 0 and dist(p) == 8]     #  9 cells
configs = list(itertools.combinations(ring, 3))             # 84 zero-slack armies
assert (len(core), len(ring), len(configs)) == (16, 9, 84)

n = len(cells)
A, b = [], []
for (a, bb, c) in jumps:                      # Q(c) <= Q(a) + Q(b)
    if a not in idx or bb not in idx:
        continue                              # a outside the region: slack by construction
    row = np.zeros(n + 1)
    row[idx[c]] += 1; row[idx[a]] -= 1; row[idx[bb]] -= 1
    A.append(row); b.append(0)
for cf in configs:                            # army value <= s
    row = np.zeros(n + 1)
    for p in core + list(cf):
        row[idx[p]] += 1
    row[n] = -1
    A.append(row); b.append(0)

Aeq = np.zeros((1, n + 1)); Aeq[0, idx[T]] = 1
obj = np.zeros(n + 1); obj[n] = 1

for label, lo in (("Q >= 0 (valid pagoda)", 0), ("Q unrestricted (NOT valid)", -60)):
    res = linprog(obj, A_ub=np.array(A), b_ub=b, A_eq=Aeq, b_eq=[1],
                  bounds=[(lo, None if lo == 0 else 60)] * n + [(None, None)], method="highs")
    print(f"{label}: best worst-case army value = {res.fun:.9f}  (target = 1)")
