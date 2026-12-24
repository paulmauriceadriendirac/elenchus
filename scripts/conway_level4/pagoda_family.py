"""How the weight in ConwayLevel4.lean was found, and what the pagoda method can and cannot do.

Conway's weight gives the 19 best cells of the half-plane total weight exactly 1 against a target
on row 4.  So a 19-soldier army that reaches the target keeps weight exactly 1.  It must be one of
84 armies (the 16 cells within distance 7 of the target plus 3 of the 9 cells at distance 8), and
all its jumps go straight toward the target.  For such a play it is enough to have a potential Q
with Q(landing) <= Q(jumper) + Q(jumped) on those jumps and Q(army) < Q(target).

Results printed below:
  1. One Q for all 84 armies at once: the linear program has optimum exactly 1.  Impossible.
  2. One Q per army: every one of the 84 armies has a nonnegative Q with Q(army) <= 0.953.
  3. One asymmetric Q together with its mirror image covers all 84.  The integer version used in
     the Lean proof has Q(target) = 42.  No integer Q with a smaller target value works (tested
     with cell values between 0 and three times the target value).

An earlier version of this script ran only step 1 and concluded that no pagoda proof exists.
That conclusion was wrong.
"""
import itertools
import numpy as np
from scipy.optimize import Bounds, LinearConstraint, linprog, milp
from scipy.sparse import lil_matrix

T = (0, 4)
dist = lambda p: abs(p[0] - T[0]) + abs(p[1] - T[1])
mirror = lambda p: (-p[0], p[1])
cells = [(x, y) for x in range(-8, 9) for y in range(-4, 5) if dist((x, y)) <= 8]
idx = {c: i for i, c in enumerate(cells)}
n = len(cells)
jumps = []                                    # jumps straight toward the target
for c in cells:
    for v in [(1, 0), (-1, 0), (0, 1), (0, -1)]:
        b = (c[0] - v[0], c[1] - v[1]); a = (c[0] - 2 * v[0], c[1] - 2 * v[1])
        if a in idx and b in idx and dist(a) == dist(c) + 2 and dist(b) == dist(c) + 1:
            jumps.append((a, b, c))
core = [p for p in cells if p[1] <= 0 and dist(p) <= 7]
ring = sorted(p for p in cells if p[1] <= 0 and dist(p) == 8)
triples = list(itertools.combinations(ring, 3))
assert (len(core), len(ring), len(triples), len(jumps)) == (16, 9, 84, 105)


def best(armies):
    """min over Q >= 0 with Q(T) = 1 of the largest army value"""
    A = np.zeros((len(jumps) + len(armies), n + 1))
    for r, (a, b, c) in enumerate(jumps):
        A[r, idx[c]] += 1; A[r, idx[a]] -= 1; A[r, idx[b]] -= 1
    for r, army in enumerate(armies):
        for p in army:
            A[len(jumps) + r, idx[p]] += 1
        A[len(jumps) + r, n] = -1
    Aeq = np.zeros((1, n + 1)); Aeq[0, idx[T]] = 1
    obj = np.zeros(n + 1); obj[n] = 1
    return linprog(obj, A_ub=A, b_ub=np.zeros(len(A)), A_eq=Aeq, b_eq=[1],
                   bounds=[(0, None)] * n + [(None, None)], method="highs").fun


armies = [core + list(t) for t in triples]
print(f"1. one Q for all 84 armies: optimum {best(armies):.9f} (target = 1)")
per = [best([a]) for a in armies]
print(f"2. one Q per army: worst optimum {max(per):.4f}, best {min(per):.4f}")


def integer_q(target):
    """an integer Q with Q(T) = target such that Q or its mirror image excludes every army"""
    orbits = sorted({min(t, tuple(sorted(map(mirror, t)))) for t in triples})
    N = n + 2 * len(orbits); big = 57 * target
    rows, lo, hi = [], [], []
    for a, b, c in jumps:
        rows.append({idx[c]: 1, idx[a]: -1, idx[b]: -1}); lo.append(-np.inf); hi.append(0)
    for i, t in enumerate(orbits):
        for s in range(2):
            row = {n + 2 * i + s: big}
            for p in core + list(t):
                p = mirror(p) if s else p
                row[idx[p]] = row.get(idx[p], 0) + 1
            rows.append(row); lo.append(-np.inf); hi.append(target - 1 + big)
        rows.append({n + 2 * i: 1, n + 2 * i + 1: 1}); lo.append(1); hi.append(np.inf)
    A = lil_matrix((len(rows), N))
    for r, row in enumerate(rows):
        for k, v in row.items():
            A[r, k] = v
    l = np.zeros(N); u = np.concatenate([np.full(n, 3 * target), np.ones(2 * len(orbits))])
    l[idx[T]] = u[idx[T]] = target
    r = milp(np.concatenate([np.full(n, .001), np.zeros(2 * len(orbits))]),
             constraints=LinearConstraint(A.tocsr(), lo, hi), integrality=np.ones(N),
             bounds=Bounds(l, u))
    return None if r.x is None else np.rint(r.x[:n]).astype(int)


for target in range(1, 43):
    Q = integer_q(target)
    if Q is not None:
        break
print(f"3. smallest integer target value: {target}")

# The table used in ConwayLevel4.lean, checked independently of the solver.
TABLE = [[0, 2, 2, 4, 6, 10, 16, 26, 42, 24, 18, 9, 9, 6, 3, 3, 0],
         [0, 0, 2, 2, 4, 6, 10, 16, 26, 15, 11, 6, 5, 2, 3, 0, 0],
         [0, 0, 0, 2, 2, 4, 6, 10, 16, 9, 7, 3, 4, 4, 0, 0, 0],
         [0, 0, 0, 0, 2, 2, 4, 6, 10, 6, 4, 3, 1, 2, 0, 0, 0],
         [0, 0, 0, 0, 0, 2, 2, 4, 6, 3, 3, 0, 3, 0, 0, 0, 0],
         [0, 0, 0, 0, 0, 0, 2, 2, 4, 3, 1, 3, 0, 0, 0, 0, 0],
         [0, 0, 0, 0, 0, 0, 0, 2, 2, 0, 2, 0, 0, 0, 0, 0, 0],
         [0, 0, 0, 0, 0, 0, 0, 0, 2, 3, 0, 0, 0, 0, 0, 0, 0],
         [0] * 17]
q = lambda p: TABLE[4 - p[1]][p[0] + 8]
assert all(q(c) <= q(a) + q(b) for a, b, c in jumps)
assert q(T) == 42 and sum(map(q, core)) == 38
worst = max(min(sum(map(q, a)), sum(q(mirror(p)) for p in a)) for a in armies)
print(f"   Lean table: target 42, core 38, worst army (up to reflection) {worst}")
