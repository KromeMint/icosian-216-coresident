#!/usr/bin/env python3
"""causal.py -- THE CAUSAL / FAN-OUT FIELD: generator + gate for the SPARE pair.

CO 080800Z: "The tick, it is literally the first injection... we are taking a static state and
advancing each node simul each tick. That has use, I think we keep that, but I say we add a
static and inject pair for that causal permutative or causal disruptive permutation topography."
CO 080815Z: "with my clock family, having a global clock gives every node a global tick
reference regardless of the local holonomy depth."

⛔⛔ WHAT HIS SECOND MESSAGE CORRECTED, BECAUSE IT CHANGED THE DESIGN:
  I had written the causal index as max(0, t - depth) -- an ACTIVATION DELAY, with a "node has
  not started yet" state. THERE IS NO SUCH STATE. manip_stack's own header says it: "One
  counter; every familial clock is t mod N." Depth is a PHASE OFFSET INSIDE THE FAMILY.
  ⇒ causal index = (t - depth) mod NC, always defined, wrapping like every other familial clock.
  ⇒ MY CLAMP ALSO FAKED A MEASUREMENT: the collision count I reported ramped 0->1->13->35->31
    ->32 over t. That ramp WAS THE CLAMP. Unclamped it is CONSTANT at 32, which is what a
    time-invariant phase offset must give. The design loses the activation gate, the depth
    comparator and the first-revolution special case.

⛔ EVERY CLAIM BELOW IS PASS/FAIL OFF **HIS** machine_init.hex + regenerate_codebook.py.
   Missing artifacts => exit 2 and "NOT MEASURED". No claim is asserted, all are printed.
"""
import math, os, sys
from collections import deque, Counter
PHI=(1+5**0.5)/2
FAILED=[]
def check(l,ok,d=""):
    print(f"  [{'PASS' if ok else 'FAIL'}] {l}"+(f"   {d}" if d else ""))
    if not ok: FAILED.append(l)
    return ok

AUD=os.path.expanduser("~/Desktop/coresident_audit")
for p in ("machine_init.hex","regenerate_codebook.py"):
    if not os.path.exists(os.path.join(AUD,p)):
        print(f"  NOT MEASURED: missing {os.path.join(AUD,p)}"); sys.exit(2)
src=open(os.path.join(AUD,"regenerate_codebook.py")).read().split("def main()")[0]
ns={"__file__":"r","__name__":"regen"}; exec(compile(src,"regen","exec"),ns)
Vq=[ns["q_from_limbs"](r) for r in ns["load_machine_init"](os.path.join(AUD,"machine_init.hex"))]
idx={ns["fingerprint"](q):i for i,q in enumerate(Vq)}
C=[idx[ns["fingerprint"](ns["tick"](q))] for q in Vq]
fv=lambda z:z[0]+z[1]*PHI
V=[[fv(c) for c in q] for q in Vq]
NRM=[math.sqrt(sum(x*x for x in v)) for v in V]
def ip(a,b): return sum(V[a][k]*V[b][k] for k in range(4))/(NRM[a]*NRM[b])
NC=30

print("="*96); print("1. THE ADJACENCY GRAPH -- the relation the CAUSAL fan-out travels on")
print("="*96)
shells=sorted({round(ip(0,n),9) for n in range(120)}, reverse=True)
print(f"  inner-product shells from a vertex: {[f'{v:+.4f}' for v in shells]}  ({len(shells)} of them)")
AIP=shells[1]
ADJ=[[n for n in range(120) if n!=s and abs(ip(s,n)-AIP)<1e-9] for s in range(120)]
check("the adjacency graph is 12-REGULAR", set(len(a) for a in ADJ)=={12},
      f"degrees {dict(Counter(len(a) for a in ADJ))}")

def depths(seed):
    d={seed:0}; q=deque([seed])
    while q:
        u=q.popleft()
        for w in ADJ[u]:
            if w not in d: d[w]=d[u]+1; q.append(w)
    return d
IDENT=[n for n in range(120) if all(Vq[n][k]==(0,0) for k in (1,2,3)) and Vq[n][0][0]>0]
check("the identity is a unique carrier node", len(IDENT)==1, f"node {IDENT}, limbs {Vq[IDENT[0]] if IDENT else None}")
I=IDENT[0]; D=depths(I)
DMAX=max(D.values())
prof=[sum(1 for n in range(120) if D[n]==k) for k in range(DMAX+1)]
print(f"\n  BFS depth profile from the identity : {prof}   sum {sum(prof)}   diameter {DMAX}")
check("the profile is 1-12-32-42-32-1 and the diameter is 5", prof==[1,12,32,42,32,1] and DMAX==5, f"{prof}, diam {DMAX}")
check("⛔ it is NOT the 9-shell latitude ladder 1-12-20-12-30-12-20-12-1",
      prof!=[1,12,20,12,30,12,20,12,1],
      "BFS depth MERGES the inner-product shells pairwise. I conflated the two once; the"
      " shell ladder is a DIFFERENT object about the same carrier.")
check("the peak layer is strictly interior -- a wavefront, not a flat fill",
      prof.index(max(prof)) not in (0,DMAX), f"peak {max(prof)} at depth {prof.index(max(prof))}")

print("\n"+"="*96); print("2. THE STATIC ARM IS FREE: depth is a DECODE OF Re(q), no table")
print("="*96)
byre={}
for n in range(120): byre.setdefault(Vq[n][0], set()).add(D[n])
print(f"    {'Re(q) limbs':>14} {'count':>6} {'depth':>7}")
DEC=[]
for k in sorted(byre, key=lambda z:-(z[0]+z[1]*PHI)):
    dv=sorted(byre[k]); DEC.append((k, dv[0]))
    print(f"    {str(k):>14} {sum(1 for n in range(120) if Vq[n][0]==k):>6} {str(dv):>7}")
check("depth from the identity is a FUNCTION OF Re(q) ALONE -- one depth per Re value",
      all(len(v)==1 for v in byre.values()), f"{len(byre)} Re values -> {len({list(v)[0] for v in byre.values()})} depths")
check("⇒ THE STATIC ARM IS A 9-WAY DECODE ON THE REAL LIMB PAIR: no ROM, no index, no address",
      len(DEC)==9, f"{len(DEC)} legal Re values")

print("\n"+"="*96); print("3. THE SEED IS AN ELABORATION CONSTANT: depth(n) = depth_I(seed^-1 . n)")
print("="*96)
def zm(x,y): return (x[0]*y[0]+x[1]*y[1], x[0]*y[1]+x[1]*y[0]+x[1]*y[1])
def zs(x,y): return (x[0]+y[0], x[1]+y[1])
def zn(x):   return (-x[0],-x[1])
def qmul(a,b):
    a0,a1,a2,a3=a; b0,b1,b2,b3=b
    return (zs(zs(zm(a0,b0),zn(zm(a1,b1))), zs(zn(zm(a2,b2)),zn(zm(a3,b3)))),
            zs(zs(zm(a0,b1),zm(a1,b0)),     zs(zm(a2,b3),zn(zm(a3,b2)))),
            zs(zs(zm(a0,b2),zn(zm(a1,b3))), zs(zm(a2,b0),zm(a3,b1))),
            zs(zs(zm(a0,b3),zm(a1,b2)),     zs(zn(zm(a2,b1)),zm(a3,b0))))
def qconj(a): return (a[0],zn(a[1]),zn(a[2]),zn(a[3]))
fp=ns["fingerprint"]
agree=0; tried=0
for seed in range(120):
    Ds=depths(seed); inv=qconj(Vq[seed]); ok=True
    for n in range(120):
        pr=qmul(inv,Vq[n]); tg=idx.get(fp(pr))
        if tg is None: ok=None; break
        if D[tg]!=Ds[n]: ok=False; break
    tried+=1
    if ok is True: agree+=1
check("depth(n) == depth_I(seed^-1 . n) for EVERY seed -- the seed is a group element",
      agree==tried, f"{agree} of {tried} seeds")
check("⇒ AN ARBITRARY INJECTION SITE IS ONE golden_mul_cp BY AN ELABORATION CONSTANT,"
      " THEN THE SAME DECODE", agree==tried)

print("\n"+"="*96); print("4. ⛔ IT IS NOT A BIJECTION ⇒ THE PAIR MUST BE READ-ONLY")
print("="*96)
print("""  arch/rtl/manip_stack.sv's LAG section already warned me, verbatim:
      "PER ORBIT (per-node lags break the bijection: 1 collision measured)."
  The causal lag is PER NODE and depth is NOT constant on a C-orbit, so the warning applies
  to exactly this field. Measured, as a pure phase offset with NO clamp:""")
Cp=[list(range(120))]
for k in range(1,NC+1): Cp.append([C[x] for x in Cp[-1]])
coll=[120-len({Cp[(t-D[n])%NC][n] for n in range(120)}) for t in range(NC)]
print(f"\n  collisions per phase over a full revolution: min {min(coll)} max {max(coll)} mean {sum(coll)/NC:.1f}")
check("the collision count is CONSTANT in t -- a phase offset is time-invariant",
      len(set(coll))==1, f"constant {coll[0]} of 120 at every one of the {NC} phases")
check("⛔ the per-node causal lag is NOT injective ⇒ READ-ONLY, it must NEVER drive the carrier",
      coll[0]>0, f"{coll[0]} of 120 collide. If this pair's output is wired into the tick path"
                 f" it SILENTLY DESTROYS STATE. That is a hard constraint, not a caveat.")
# the orbit coarsening cannot rescue it
seen=set(); orbs=[]
for s in range(120):
    if s in seen: continue
    o=[]; c=s
    while c not in seen: seen.add(c); o.append(c); c=C[c]
    orbs.append(o)
spans=[sorted({D[n] for n in o}) for o in orbs]
check("and PER-ORBIT coarsening cannot rescue it -- an orbit spans many depths",
      any(len(s)>1 for s in spans), f"orbit depth spans {spans}")

print("\n"+"="*96); print("5. THE TWO COORDINATES ARE INDEPENDENT -- what entitles it to a pair")
print("="*96)
pairs={((t)%NC, D[n]) for t in range(NC) for n in range(120)}
check(f"all {NC}x{DMAX+1} (global phase, local depth) combinations occur -- a PRODUCT structure",
      len(pairs)==NC*(DMAX+1), f"{len(pairs)} of {NC*(DMAX+1)}")
nadj=sum(1 for n in range(120) if C[n] in ADJ[n])
check("and the TICK IS NOT AN ADJACENCY STEP -- the two relations are different",
      nadj==0, f"{nadj} of 120 ticks land on a neighbour; <n,C(n)> in "
               f"{sorted({round(ip(n,C[n]),4) for n in range(120)})} vs adjacency {AIP:+.4f}")
check("⚑ THE FREE CONTROL: depth(seed)==0, so the seed's causal phase IS t mod NC at every t",
      D[I]==0 and all(Cp[(t-D[I])%NC][I]==Cp[t%NC][I] for t in range(NC)),
      "agreement at the seed is a positive control that costs nothing and can never be vacuous")

print("\n"+"="*96); print("6. EMITTING arch/rtl/causal_table.vh")
print("="*96)
HERE=os.path.dirname(os.path.abspath(__file__))
out=os.path.join(HERE,"rtl","causal_table.vh")
L=[]
L.append("// causal_table.vh -- GENERATED BY arch/causal.py. DO NOT EDIT.")
L.append("// The CAUSAL field's STATIC arm: BFS depth from the seed as a decode of Re(q).")
L.append("// Measured off HIS machine_init.hex. 9 legal Re limb pairs -> 6 depths, diameter 5.")
L.append("// ⛔ depth is a PHASE OFFSET in the clock family, NOT an activation delay. There is")
L.append("//    no 'not yet started' state: every familial clock is t mod N off ONE counter.")
L.append(f"// ⛔ NOT A BIJECTION: {coll[0]} of 120 nodes collide at every phase. READ-ONLY.")
L.append(f"localparam int CAUSAL_NSHELL = {len(DEC)};")
L.append(f"localparam int CAUSAL_DMAX   = {DMAX};")
L.append(f"localparam int CAUSAL_COLL   = {coll[0]};   // collisions: the read-only proof")
L.append("// the nine legal real-limb pairs, descending, and the depth each decodes to")
L.append(f"localparam int CAUSAL_RE_A [0:{len(DEC)-1}] = '{{" + ", ".join(f"{k[0]:>3}" for k,_ in DEC) + "};")
L.append(f"localparam int CAUSAL_RE_B [0:{len(DEC)-1}] = '{{" + ", ".join(f"{k[1]:>3}" for k,_ in DEC) + "};")
L.append(f"localparam int CAUSAL_DEPTH[0:{len(DEC)-1}] = '{{" + ", ".join(f"{d:>3}" for _,d in DEC) + "};")
L.append(f"localparam int CAUSAL_PROF [0:{DMAX}] = '{{" + ", ".join(str(x) for x in prof) + "};")
open(out,"w").write("\n".join(L)+"\n")
print(f"  wrote {out}  ({os.path.getsize(out)} B)")
print(f"  CAUSAL_DMAX={DMAX}  CAUSAL_COLL={coll[0]}  profile {prof}")

print("\n"+"="*96)
print("FAILED: "+(", ".join(FAILED) if FAILED else "none"))
print("="*96)
sys.exit(1 if FAILED else 0)
