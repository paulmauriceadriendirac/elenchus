import sys, re
def check(w, army, moves, target_row):
    S = set(army)
    assert all(0 <= x < w and y <= 0 for x, y in S)
    for (a, v) in moves:
        assert v in [(1,0),(-1,0),(0,1),(0,-1)]
        c = (a[0]+v[0], a[1]+v[1]); b = (c[0]+v[0], c[1]+v[1])
        assert a in S and c in S and b not in S and 0 <= b[0] < w, (a, v)
        S = (S - {a, c}) | {b}
    assert any(y >= target_row for _, y in S)
    return sorted(S)
def parse(line):
    return [tuple(map(int, t)) for t in re.findall(r"\((-?\d+),(-?\d+)\)", line)]
plays = {}
plays[1] = (1, [(0,-1),(0,0)], [((0,-1),(0,1))], 1)
a3 = parse("(0,0) (1,0) (2,0) (0,-1) (1,-1) (2,-1) (0,-2) (1,-2) (2,-2) (0,-3)")
m3 = parse("(0,-1)+(0,1) (0,-3)+(0,1) (2,-2)+(-1,0) (0,-2)+(0,1) (0,0)+(0,1) (2,0)+(-1,0) (2,-1)+(-1,0) (0,-1)+(0,1) (0,1)+(0,1)")
plays[3] = (3, a3, list(zip(m3[0::2], m3[1::2])), 3)
a5 = parse("(0,0) (1,0) (2,0) (3,0) (4,0) (0,-1) (1,-1) (2,-1) (3,-1) (4,-1) (0,-2) (1,-2) (2,-2) (3,-2) (4,-2) (0,-3) (1,-3) (2,-3) (3,-3) (4,-3) (2,-4)")
m5 = parse("(2,-1)+(0,1) (2,-3)+(0,1) (4,-3)+(-1,0) (2,-4)+(0,1) (0,-3)+(1,0) (4,0)+(-1,0) (2,0)+(0,1) (0,0)+(1,0) (2,-1)+(0,1) (2,-3)+(0,1) (3,-2)+(0,1) (1,-2)+(0,1) (4,-2)+(0,1) (0,-2)+(0,1) (4,0)+(-1,0) (2,1)+(0,1) (2,-1)+(0,1) (0,0)+(1,0) (2,0)+(0,1) (2,2)+(0,1)")
plays[5] = (5, a5, list(zip(m5[0::2], m5[1::2])), 4)
for k, (w, army, moves, r) in plays.items():
    print(w, len(army), len(moves), check(w, army, moves, r))
    lean_army = ", ".join(f"({x}, {y})" for x, y in army)
    lean_moves = ", ".join(f"(({a[0]}, {a[1]}), ({v[0]}, {v[1]}))" for a, v in moves)
    print("  ARMY {" + lean_army + "}")
    print("  MOVES [" + lean_moves + "]")
