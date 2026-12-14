# Generates ConwayMinArmies.lean: minimum armies on boards of width 5-8 (row 4), plus the table.
import sympy as sp, mpmath as mp
mp.mp.dps = 60
W_ = sp.Symbol('ω')
OMf = (mp.sqrt(5) - 1) / 2
minpoly = W_**2 + W_ - 1
R = 4

def fval(e):  # numeric value of a sympy expression in ω
    e = sp.sympify(e)
    return mp.mpf(sp.N(e.subs(W_, sp.Rational(1, 1) * (sp.sqrt(5) - 1) / 2), 60))

def reduce_lin(e):  # reduce polynomial in ω modulo ω^2+ω-1 -> a + b ω
    q, r = sp.div(sp.Poly(sp.expand(e), W_), sp.Poly(minpoly, W_))
    return sp.expand(r.as_expr())

def lean_expr(e):
    e = sp.expand(sp.sympify(e))
    s = sp.sstr(e, order='lex').replace('**', ' ^ ')
    return s

# column-weight vectors per (w, c): None = plain Conway (gc c)
special = {
    (6, 2): [sp.Rational(1, 2), sp.Rational(1, 2), 1, sp.Rational(1, 2), sp.Rational(1, 2), 0],
    (6, 3): [0, sp.Rational(1, 2), sp.Rational(1, 2), 1, sp.Rational(1, 2), sp.Rational(1, 2)],
    (7, 3): [0, sp.Rational(1, 2), sp.Rational(1, 2), 1, sp.Rational(1, 2), sp.Rational(1, 2), 0],
    (8, 3): [0, W_, W_**2, 1, W_, W_**2, W_**3, W_**4],
    (8, 4): [W_**4, W_**3, W_**2, W_, 1, W_**2, W_, 0],
}
K = {5: 20, 6: 20, 7: 19, 8: 19}

def gvec(w, c):
    if (w, c) in special: return special[(w, c)]
    return [W_**abs(x - c) for x in range(w)]

def check_pagoda(g):
    w = len(g); ok = True
    for x in range(w - 2):
        ok &= fval(g[x + 2]) <= fval(g[x]) + fval(g[x + 1]) + mp.mpf(10)**-40
        ok &= fval(g[x]) <= fval(g[x + 2]) + fval(g[x + 1]) + mp.mpf(10)**-40
    return ok

def plan(w, c):
    g = gvec(w, c); k = K[w]
    assert check_pagoda(g), (w, c)
    assert fval(g[c]) == 1
    cells = []
    for x in range(w):
        for j in range(0, 30):
            cells.append((fval(g[x] * W_**(R + j)), x, j))
    cells.sort(key=lambda t: -t[0])
    tv = cells[k - 1][0]
    # tau as an exact expression: value of the k-th best cell
    _, tx, tj = cells[k - 1]
    tau = sp.expand(g[tx] * W_**(R + tj))
    eps = mp.mpf(10)**-40
    m = [sum(1 for j in range(30) if fval(g[x] * W_**(R + j)) >= tv - eps) for x in range(w)]
    # bound value
    total = k * tau + sum(g[x] * W_**(R + j) - tau for x in range(w) for j in range(m[x]))
    B = fval(total)
    assert B < 1, (w, c, B)
    # sanity: hin / hout numerics
    for x in range(w):
        if m[x] > 0: assert fval(g[x] * W_**(R + m[x] - 1)) >= tv - eps
        assert fval(g[x] * W_**(R + m[x])) < tv - eps or fval(g[x]) == 0
    return g, k, tau, m, B

def gdef(name, g):
    parts = []
    for x, v in enumerate(g):
        parts.append(f"if x = {x} then {lean_expr(v)} else ")
    return f"noncomputable def {name} (x : ℤ) : ℝ :=\n  " + "".join(parts) + "0\n"

def mdef(name, m):
    parts = "".join(f"if x = {x} then {v} else " for x, v in enumerate(m))
    return f"def {name} (x : ℕ) : ℕ := {parts}0\n"

POWS = ", ".join(f"ωp{n}" for n in range(2, 21))
NUM = f"first | done | (ring_nf <;> linarith [{POWS}, hl, hh, hω]) | linarith [{POWS}, hl, hh, hω]"

out = []
out.append(open('/home/claude/gen/header.lean').read())
# power lemmas
for n in range(2, 21):
    lin = reduce_lin(W_**n)
    q, r = sp.div(sp.Poly(W_**n - lin, W_), sp.Poly(minpoly, W_))
    assert r.as_expr() == 0
    out.append(f"lemma ωp{n} : ω ^ {n} = {lean_expr(lin)} := by\n  linear_combination ({lean_expr(q.as_expr())}) * ω_sq_add\n")
out.append(open('/home/claude/gen/generic.lean').read())

summary = []
for w in (5, 6, 7, 8):
    for c in range(w):
        g, k, tau, m, B = plan(w, c)
        summary.append((w, c, k, m, float(B), (w, c) in special))
        mname = f"m{w}_{c}"
        out.append(mdef(mname, m))
        if (w, c) in special:
            gname = f"g{w}_{c}"
            out.append(gdef(gname, g))
            out.append(f"""lemma {gname}_pag : PagodaW {w} {gname} where
  nonneg x := by
    have := ω_pos
    unfold {gname}; split_ifs <;> positivity
  right x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < {w - 2} := by push_cast at hx; omega
    interval_cases x <;> norm_num [{gname}] <;> {NUM}
  left x hx0 hx := by
    have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
    have hxw : x < {w - 2} := by push_cast at hx; omega
    interval_cases x <;> norm_num [{gname}] <;> {NUM}
""")
            gterm, pag, unf = gname, f"{gname}_pag", gname
        else:
            gterm, pag, unf = f"(gc {c})", f"(gc_pagoda {w} {c})", "gc"
        out.append(f"""lemma bnd{w}_{c} (cc : Pos) (hc2 : 4 ≤ cc.2) (S : Finset Pos)
    (hS : ∀ p ∈ S, InStrip {w} p ∧ p.2 ≤ 0) (hcard : S.card ≤ {k}) : GW {gterm} cc S < 1 := by
  have hl := ω_lo; have hh := ω_hi; have hω := ω_pos
  refine cells_bound_top (w := {w}) (r := 4) (k := {k}) {pag}.nonneg {mname}
    (τ := {lean_expr(tau)}) (by positivity) ?_ ?_ ?_ cc (by exact_mod_cast hc2) S hS hcard
  · intro x hx hm
    interval_cases x <;> first | (norm_num [{mname}] at hm; done) | (norm_num [{mname}, {unf}] <;> {NUM})
  · intro x hx
    interval_cases x <;> norm_num [{mname}, {unf}] <;> {NUM}
  · norm_num [Finset.sum_range_succ, {mname}, {unf}]
    {NUM}
""")
    # width theorem
    k = K[w]
    cases = []
    for c in range(w):
        gterm = f"g{w}_{c}" if (w, c) in special else f"(gc {c})"
        pag = f"g{w}_{c}_pag" if (w, c) in special else f"(gc_pagoda {w} {c})"
        unf = f"g{w}_{c}" if (w, c) in special else "gc"
        cases.append(f"  · exact key {gterm} {pag} (by rw [h]; norm_num [{unf}]) (bnd{w}_{c} c hrow S₀ hS₀ hcard)")
    alts = " ∨ ".join(f"c.1 = {c}" for c in range(w))
    pats = " | ".join("h" for _ in range(w))
    out.append(f"""/-- **No army of at most {k} soldiers reaches row 4 on the {w}-wide board.** -/
theorem fail_w{w} (S₀ : Finset Pos) (hS₀ : ∀ p ∈ S₀, InStrip {w} p ∧ p.2 ≤ 0)
    (hcard : S₀.card ≤ {k}) (S : Finset Pos) (hS : Relation.ReflTransGen (StripJump {w}) S₀ S) :
    ∀ p ∈ S, p.2 < 4 := by
  intro c hc
  by_contra hrow'
  have hrow : 4 ≤ c.2 := not_lt.mp hrow'
  have h0 : ∀ p ∈ S₀, InStrip {w} p := fun p hp => (hS₀ p hp).1
  obtain ⟨hc0, hcw⟩ := strip_invariant h0 hS c hc
  push_cast at hcw
  have key : ∀ g : ℤ → ℝ, PagodaW {w} g → g c.1 = 1 → GW g c S₀ < 1 → False := by
    intro g hg hgc hlt
    have h1 := (GW_reachW hg c h0 hS).trans_lt hlt
    have h2 : gw g c c ≤ GW g c S := single_le_sum (fun p _ => gw_nonnegW hg c p) hc
    have h3 : gw g c c = 1 := by simp [gw, hgc]
    linarith
  rcases (show {alts} by omega) with {pats}
""" + "\n".join(cases) + "\n")
out.append(open('/home/claude/gen/footer.lean').read())
open('/home/claude/conway/ConwayMinArmies.lean', 'w').write("\n".join(out))
for s in summary: print(s)
