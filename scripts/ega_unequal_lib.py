import numpy as np, itertools
def network(ns, lam, th, Phi):
    # ns: items per factor, lam/th per factor (parallel within factor)
    p=sum(ns); blk=np.repeat(np.arange(len(ns)),ns)
    L=np.zeros((p,len(ns)))
    for i in range(p): L[i,blk[i]]=lam[blk[i]]
    Th=np.diag([th[blk[i]] for i in range(p)])
    S=L@Phi@L.T+Th
    P=np.linalg.inv(S); d=np.sqrt(np.diag(P))
    R=-P/np.outer(d,d); np.fill_diagonal(R,0)
    return np.abs(R),blk
def modQ(W,c):
    k=W.sum(1); m2=k.sum(); B=W-np.outer(k,k)/m2
    same=(c[:,None]==c[None,:])
    return (B*same).sum()
def all_partitions(n):
    # restricted growth strings
    def rec(i,cur,mx):
        if i==n: yield np.array(cur); return
        for v in range(mx+2):
            yield from rec(i+1,cur+[v],max(mx,v))
    yield from rec(1,[0],0)
def best(W):
    bestv=-1e9;bp=None
    for c in all_partitions(len(W)):
        v=modQ(W,c)
        if v>bestv+1e-12: bestv=v;bp=c
    return bestv,bp
def signcond(W,blk):
    k=W.sum(1); B=W-np.outer(k,k)/k.sum()
    K=blk.max()+1; ok=True; info={}
    for a in range(K):
        for b in range(K):
            ia=np.where(blk==a)[0]; ib=np.where(blk==b)[0]
            if a==b:
                if len(ia)>=2: v=B[ia[0],ia[1]]; info[(a,a)]=v; ok&=v>0
            else:
                v=B[ia[0],ib[0]]; info[(a,b)]=v; ok&=v<0
    return ok,info
