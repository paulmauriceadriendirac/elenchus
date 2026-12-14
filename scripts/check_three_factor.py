# Checks for: (1) exact 3-factor bridge formula; (2) sign invariance of N[b,c] under changes to
# clusters b and c; (3) the concrete example. Uses the full Sigma -> precision -> pcor pipeline.
import numpy as np, sympy as sp
rng = np.random.default_rng(1)

# (1) symbolic, general factor covariance
p00,p11,p22,x,y,z,a,b,c = sp.symbols('p00 p11 p22 x y z a b c')
Phi = sp.Matrix([[p00,x,y],[x,p11,z],[y,z,p22]])
A = Phi*sp.diag(a,b,c) + sp.eye(3)
Delta = sp.expand(A.det())
rhs = Phi[:,1]
# Cramer: Delta * n0 = det(A with column 0 replaced by rhs)
A0 = A.copy(); A0[:,0] = rhs
num = sp.expand(A0.det())
print("Delta =", Delta)
print("num   =", sp.factor(num))
# certificate: adj(A) row 0 dotted with (A n - rhs)
adj = A.adjugate()
print("cofactor multipliers for linear_combination:")
for k in range(3): print(" eq", k, ":", sp.factor(adj[0,k]))

def model(blocks, K, Phi):
    blk = np.concatenate([[k]*n for k,n in enumerate(blocks)])
    lam = rng.uniform(0.3, 0.9, len(blk)); th = rng.uniform(0.2, 1.0, len(blk))
    L = np.zeros((len(blk), K)); L[np.arange(len(blk)), blk] = lam
    Sig = L @ Phi @ L.T + np.diag(th)
    Kp = np.linalg.inv(Sig); d = np.sqrt(np.diag(Kp))
    pc = -Kp/np.outer(d,d)
    S = np.array([np.sum((lam**2/th)[blk==k]) for k in range(K)])
    return blk, pc, S

def randPhi(K):
    while True:
        G = rng.normal(size=(K,K+1)); C = G@G.T; s = np.sqrt(np.diag(C)); C = C/np.outer(s,s)
        C = C * rng.uniform(0.5, 2.0)  # non-unit variances allowed? keep a common scale
        if np.all(np.linalg.eigvalsh(C) > 1e-3): return C

bad = 0; neg = 0; trials = 3000
for _ in range(trials):
    Ph = randPhi(3)
    blocks = rng.integers(1, 5, 3)
    blk, pc, S = model(blocks, 3, Ph)
    pred = Ph[0,1]*(1 + S[2]*Ph[2,2]) - S[2]*Ph[0,2]*Ph[1,2]
    i = np.where(blk==0)[0][0]; j = np.where(blk==1)[0][0]
    if np.sign(pc[i,j]) != np.sign(pred): bad += 1
    if pc[i,j] < 0 and np.all(Ph[np.triu_indices(3,1)] > 0): neg += 1
print(f"(1) 3-factor sign rule: {bad} violations / {trials}; negative bridge with all-positive Phi: {neg}")

# (2) invariance: change cluster b and c measurement, sign of N[b,c] fixed
bad = 0
for _ in range(2000):
    K = rng.integers(3, 6); Ph = randPhi(K)
    S = rng.uniform(0, 5, K); b_, c_ = rng.choice(K, 2, replace=False)
    S2 = S.copy(); S2[b_] = rng.uniform(0, 20); S2[c_] = rng.uniform(0, 20)
    N1 = np.linalg.inv(np.linalg.inv(Ph) + np.diag(S)); N2 = np.linalg.inv(np.linalg.inv(Ph) + np.diag(S2))
    if np.sign(N1[b_,c_]) != np.sign(N2[b_,c_]): bad += 1
    # resolvent identity at row b when only b changes
    S3 = S.copy(); S3[b_] = rng.uniform(0, 20)
    N3 = np.linalg.inv(np.linalg.inv(Ph) + np.diag(S3))
    lhs = N1[b_,:]; rhs = N3[b_,:]*(1 + (S3[b_]-S[b_])*N1[b_,b_])
    if not np.allclose(lhs, rhs): bad += 1
print(f"(2) invariance + resolvent identity: {bad} failures / 2000")

# (3) the example: one item per factor, lambda = theta = 1 (S = 1 each)
Ph = np.array([[1, .2, .7],[.2, 1, .7],[.7, .7, 1]])
Sig = Ph + np.eye(3); Kp = np.linalg.inv(Sig); d = np.sqrt(np.diag(Kp))
print("(3) eig(Phi) =", np.linalg.eigvalsh(Ph).round(4), " corr(X) =", (Sig/np.sqrt(np.outer(np.diag(Sig),np.diag(Sig))))[0,1].round(4),
      " pcor01 =", (-Kp[0,1]/(d[0]*d[1])).round(5))
