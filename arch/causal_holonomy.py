#!/usr/bin/env python3
"""Does the CAUSAL field close, and at what order?

⛔ FIRST, A CORRECTION TO MY OWN QUESTION. In M20 I wrote "the causal field's own holonomy
   closure is NOT MEASURED -- the synchronous arm closes at 30, and with per-node offsets the
   return condition is not obviously 30." Think before measuring: the offset is CONSTANT PER
   NODE, so the read R_t(n) = C^((t-depth(n)) mod 30)(n) satisfies R_(t+30) == R_t identically.
   THE PERIOD IS 30, TRIVIALLY, AND I SHOULD HAVE SEEN THAT WITHOUT A SCRIPT. Measured below
   anyway as the positive control, because an argument I find obvious is exactly the kind I
   have been wrong about tonight.

⚑ THE QUESTION THAT IS ACTUALLY OPEN: the causal field defines a STEP, not just a read --
   G(n) = C^(1-depth(n))(n), "advance one global tick in the causal frame." G is NOT injective
   (32 collisions), so iterating it must SHRINK the image until it stabilises. The eventual
   image and the cycle on it ARE a holonomy, and that is the structure the CO's "causal
   disruptive permutation topography" would live in. That is what is measured here.
"""
import math,os,sys
from collections import deque,Counter
PHI=(1+5**0.5)/2
A=os.path.expanduser("~/Desktop/coresident_audit")
for p in ("machine_init.hex","regenerate_codebook.py"):
    if not os.path.exists(os.path.join(A,p)): print(f"NOT MEASURED: missing {p}"); sys.exit(2)
src=open(os.path.join(A,"regenerate_codebook.py")).read().split("def main()")[0]
ns={"__file__":"r","__name__":"regen"}; exec(compile(src,"regen","exec"),ns)
Vq=[ns["q_from_limbs"](r) for r in ns["load_machine_init"](os.path.join(A,"machine_init.hex"))]
idx={ns["fingerprint"](q):i for i,q in enumerate(Vq)}
C=[idx[ns["fingerprint"](ns["tick"](q))] for q in Vq]
fv=lambda z:z[0]+z[1]*PHI
V=[[fv(c) for c in q] for q in Vq]; NRM=[math.sqrt(sum(x*x for x in v)) for v in V]
def ip(a,b): return sum(V[a][k]*V[b][k] for k in range(4))/(NRM[a]*NRM[b])
AIP=sorted({round(ip(0,n),9) for n in range(120)},reverse=True)[1]
ADJ=[[n for n in range(120) if n!=s and abs(ip(s,n)-AIP)<1e-9] for s in range(120)]
I=[n for n in range(120) if all(Vq[n][k]==(0,0) for k in (1,2,3)) and Vq[n][0][0]>0][0]
D={I:0}; q=deque([I])
while q:
    u=q.popleft()
    for w in ADJ[u]:
        if w not in D: D[w]=D[u]+1; q.append(w)
NC=30
Cp=[list(range(120))]
for k in range(1,2*NC+1): Cp.append([C[x] for x in Cp[-1]])

print("="*98); print("0. CONTROL: the READ has period 30, trivially. Confirm it.")
print("="*98)
R=lambda t:[Cp[(t-D[n])%NC][n] for n in range(120)]
same=all(R(t)==R(t+NC) for t in range(NC))
print(f"  R_(t+30) == R_t for all t in 0..29 : {same}")
per=next(p for p in range(1,NC+1) if all(R(t)==R(t+p) for t in range(NC)))
print(f"  minimal period of the READ          : {per}")
print(f"  ⇒ as argued: the offset is constant per node, so the read inherits ord(C)=30.")
print(f"    MY M20 NOTE WAS WRONG TO CALL THIS OPEN. Striking it.")

print("\n"+"="*98); print("1. THE STEP G(n) = C^(1-depth(n))(n) -- iterate it, does it close?")
print("="*98)
G=[Cp[(1-D[n])%NC][n] for n in range(120)]
print(f"  G is injective?            {len(set(G))==120}   (distinct images {len(set(G))} of 120)")
cur=list(range(120)); sizes=[]
seen_imgs={}
for k in range(1,61):
    cur=[G[x] for x in cur]
    s=len(set(cur)); sizes.append(s)
print(f"  |image of G^k| for k=1..20 : {sizes[:20]}")
print(f"  stabilises at              : {sizes[-1]}  (first reached at k={sizes.index(sizes[-1])+1})")
EV=set(cur)
print(f"  EVENTUAL IMAGE size        : {len(EV)} of 120  = {len(EV)/120:.1%}")
# on the eventual image G is a bijection -> it has an order
sub={n:G[n] for n in EV}
assert set(sub.values())<=EV, "eventual image not G-invariant"
bij=len(set(sub.values()))==len(EV)
print(f"  G restricted to the eventual image is a BIJECTION : {bij}")
if bij:
    # cycle structure
    seen=set(); cyc=[]
    for s0 in EV:
        if s0 in seen: continue
        o=[]; c=s0
        while c not in seen: seen.add(c); o.append(c); c=sub[c]
        cyc.append(len(o))
    from math import gcd
    L=1
    for c in cyc: L=L*c//gcd(L,c)
    print(f"  cycle lengths on the eventual image : {dict(sorted(Counter(cyc).items()))}")
    print(f"  ⇒ THE CAUSAL HOLONOMY ORDER = lcm = {L}")
    print(f"     (the synchronous arm's order is {NC}; ratio {L/NC:.4g})")
print(f"\n  depth profile of the EVENTUAL IMAGE : {dict(sorted(Counter(D[n] for n in EV).items()))}")
print(f"  depth profile of the WHOLE carrier  : {dict(sorted(Counter(D[n] for n in range(120)).items()))}")
lost=sorted(set(range(120))-EV)
print(f"  nodes OUTSIDE the eventual image    : {len(lost)}")
print(f"  their depths                        : {dict(sorted(Counter(D[n] for n in lost).items()))}")
print("""
⇒ READ THIS CAREFULLY AND DO NOT OVERSTATE IT: the eventual image is where a causal STEP
  settles if it were iterated as a dynamics. The pair as BUILT does not iterate G -- it is a
  read-only comparison at the shared global t, which is why the 32 collisions are harmless
  there. These numbers describe what the field WOULD be if it ever drove the carrier, and are
  the quantitative reason it must not.""")
