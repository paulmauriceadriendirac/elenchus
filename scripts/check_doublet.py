# One-factor model plus one residual covariance psi between items a=0 and b=1.
# Claim: for c not in {a,b}, sign(pcor(a,c)) = sign(theta'_b*lam_a - psi*lam_b),
# where theta' are the residual variances (diagonal of the residual covariance matrix).
import numpy as np
rng = np.random.default_rng(11)
def pcor(S):
    K = np.linalg.inv(S); d = np.sqrt(np.diag(K)); P = -K/np.outer(d, d); np.fill_diagonal(P, 0); return P
bad = 0; flips = 0; n = 0
for _ in range(20000):
    p = rng.integers(3, 12); lam = rng.uniform(0.2, 0.95, p); th = 1 - lam**2
    r = rng.uniform(-0.95, 0.95); psi = r*np.sqrt(th[0]*th[1])
    R = np.diag(th); R[0, 1] = R[1, 0] = psi
    S = np.outer(lam, lam) + R
    P = pcor(S); pred = np.sign(th[1]*lam[0] - psi*lam[1])
    for c in range(2, p):
        n += 1
        if np.sign(P[0, c]) != pred: bad += 1
    if pred < 0: flips += 1
print(f"sign rule violations: {bad} / {n} edges; models where all of a's outside edges are negative: {flips}")
# example: weak item a (.4), strong item b (.8), residual correlation .35
lam = np.array([.4, .8, .6, .6, .6, .6]); th = 1 - lam**2; r = .35; psi = r*np.sqrt(th[0]*th[1])
R = np.diag(th); R[0, 1] = R[1, 0] = psi
P = pcor(np.outer(lam, lam) + R)
print("threshold r* =", round(np.sqrt(th[1]/th[0])*lam[0]/lam[1], 4), " edges from a:", np.round(P[0], 3))
