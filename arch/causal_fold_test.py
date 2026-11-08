#!/usr/bin/env python3
"""IS THE 15-CYCLE THE FOLD, OR IS 15 A COINCIDENCE?

⛔ MY RECORD'S OWN RULING ON A STRUCTURALLY IDENTICAL CASE: "SEAM3's known defect was 'import
   dead' and SEAM3 is also the orthogonal seam -- COINCIDENCE UNTIL MEASURED, and it is NOT
   measured. Do not build on it." Same discipline here. ord(C)=30 and C^15=-I is the fold, so a
   15 appearing in a derived map is suggestive and nothing more until the ACTION is compared.
⛔ And the 12 fixed points are TRIVIAL BY CONSTRUCTION: depth 1 gives exponent 1-1=0, the
   identity. Not a finding. Only the 15-cycle is.
"""
import math,os,sys
from collections import deque,Counter
PHI=(1+5**0.5)/2
A=os.path.expanduser("~/Desktop/coresident_audit")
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
for k in range(1,NC+1): Cp.append([C[x] for x in Cp[-1]])
G=[Cp[(1-D[n])%NC][n] for n in range(120)]
cur=list(range(120))
for _ in range(40): cur=[G[x] for x in cur]
EV=set(cur)
sub={n:G[n] for n in EV}
fixed=sorted(n for n in EV if sub[n]==n)
seen=set(); cycles=[]
for s0 in sorted(EV):
    if s0 in seen: continue
    o=[]; c=s0
    while c not in seen: seen.add(c); o.append(c); c=sub[c]
    cycles.append(o)
big=[o for o in cycles if len(o)>1]
print("="*98); print("THE FIXED POINTS ARE TRIVIAL -- stated before anything else")
print("="*98)
print(f"  12 fixed points, depths {sorted({D[n] for n in fixed})} -- all depth 1")
print(f"  and depth 1 => exponent (1 - 1) = 0 => G is the IDENTITY on them BY CONSTRUCTION.")
print(f"  are the fixed points EXACTLY the depth-1 nodes? "
      f"{set(fixed)==set(n for n in range(120) if D[n]==1)}")
print(f"  ⇒ NOT A FINDING. The only finding is the one long cycle.")
print("\n"+"="*98); print("IS THE 15-CYCLE THE FOLD?")
print("="*98)
cyc=big[0]
print(f"  one cycle of length {len(cyc)}; depths {dict(sorted(Counter(D[n] for n in cyc).items()))}")
# TEST 1: is G on the cycle equal to C^m for a single fixed m?
agree=[m for m in range(NC) if all(G[n]==Cp[m][n] for n in cyc)]
print(f"  G restricted to the cycle == C^m for a SINGLE m?   m in {agree}  -> {'YES' if agree else 'NO'}")
# TEST 2: what exponents does G actually use on the cycle?
ex=Counter((1-D[n])%NC for n in cyc)
print(f"  exponents G actually applies on the cycle: {dict(sorted(ex.items()))}")
print(f"  ⇒ {'a SINGLE exponent, so it IS a power of C on this set' if len(ex)==1 else 'MULTIPLE exponents -- G is NOT a power of C here'}")
# TEST 3: the fold. C^15 = -I. Does the cycle relate to it?
anti=[idx[ns['fingerprint'](tuple((-a,-b) for (a,b) in Vq[n]))] for n in range(120)]
isfold=all(Cp[15][n]==anti[n] for n in range(120))
print(f"\n  POSITIVE CONTROL on the fold itself: C^15(n) == antipode(n) for all 120?  {isfold}")
g15=cyc[0]
c=g15
for _ in range(15): c=G[c]
print(f"  G^15 returns the cycle to itself: {c==g15}")
# is G^15 the identity on the WHOLE eventual image, and is it the ANTIPODE anywhere?
gi=list(range(120))
for _ in range(15): gi=[G[x] for x in gi]
print(f"  G^15 == identity on the eventual image?  {all(gi[n]==n for n in EV)}")
print(f"  G^15 == the ANTIPODE on any node of the cycle?  "
      f"{any(gi[n]==anti[n] for n in cyc)}")
print(f"  does the cycle SET equal a C-orbit or a union of them?")
seen2=set(); orbs=[]
for s in range(120):
    if s in seen2: continue
    o=[]; cc=s
    while cc not in seen2: seen2.add(cc); o.append(cc); cc=C[cc]
    orbs.append(set(o))
hits=[len(set(cyc)&o) for o in orbs]
print(f"    overlap with the four C-orbits: {hits}  (a C-orbit has 30 nodes)")
print(f"    cycle is contained in one C-orbit? {max(hits)==len(cyc)}")
print(f"""
⇒⇒ VERDICT: {'the 15 IS structurally the fold -- G is a power of C on the cycle and G^15 acts as the fold does' if (agree and isfold) else
 'THE 15 IS NOT THE FOLD. G applies MULTIPLE DIFFERENT EXPONENTS on the cycle, so it is not a power of C there, and G^15 is the IDENTITY on the eventual image rather than the antipode. The order 15 is a property of how the depth offsets COMPOSE, not an appearance of C^15 = -I.'}
⛔ Either way the pair as built does not iterate G. These are numbers about a dynamics the
  design deliberately does not run, and they are the quantitative reason it must not.""")
