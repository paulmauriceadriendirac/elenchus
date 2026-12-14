"""Independent check that 19 soldiers cannot reach level 4 on the unbounded board.

A 19-soldier army that reaches the target must be one of the 84 zero-slack configurations and
must play only jumps that strictly reduce the distance to the target (see pagoda_lp_tight.py).
This enumerates every such play, by memoized depth-first search over positions.

Result: none of the 84 armies reaches the target.  Together with the 20-soldier play this gives
the minimum of 20, matching Bell, Hirschberg and Guerrero-Garcia (2007).  The search is not
formalized in Lean: it visits about 210,000 positions, and the repository does not use
`native_decide`.
"""
import itertools
import sys

sys.setrecursionlimit(10000)
dist = lambda p: abs(p[0]) + abs(p[1])          # target at the origin
core = [(x, y) for y in range(-7, -3) for x in range(-7, 8) if abs(x) - y <= 7]
ring = [(x, y) for y in range(-8, -3) for x in range(-8, 9) if abs(x) - y == 8]
assert (len(core), len(ring)) == (16, 9)
dirs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
seen = {}

def solvable(S):
    if len(S) == 1:
        return S == frozenset({(0, 0)})
    if S in seen:
        return seen[S]
    result = False
    for a in S:
        for v in dirs:
            b = (a[0] + v[0], a[1] + v[1]); c = (b[0] + v[0], b[1] + v[1])
            if b in S and c not in S and dist(b) == dist(a) - 1 and dist(c) == dist(b) - 1:
                if solvable(S - {a, b} | {c}):
                    result = True
                    break
        if result:
            break
    seen[S] = result
    return result

hits = sum(solvable(frozenset(core + list(R))) for R in itertools.combinations(ring, 3))
print(f"{hits} of 84 zero-slack 19-soldier armies reach level 4; {len(seen)} positions visited")
