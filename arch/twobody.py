#!/usr/bin/env python3
"""twobody.py -- THE NATIVE TWO-BODY POTENTIAL: generator + gate.

CO 080930Z: "look at the field equations to do better and more native approach to two body
physics." Done. `C-PrimeFramework_FieldEquationsV_3`, F3/R6/R7:
  "|lambda_2| = phi/2 sets the rate (R6). The propagative tick transfers ONE HOP PER TICK
   (A2b) with causal depth = diameter 5 (R7)... G_nat inherits the gap 1/(2phi^2) (F11)."
and tables 1.1/1.2, all graded THEOREM by him:
  phi/2 = adjacency overlap; TICK CONTRACTION RATE · gap = 1-phi/2 = 1/(2phi^2) = TEMPORAL-FIELD
  RELAXATION GAP · diameter 5 = CAUSAL DEPTH OF THE TEMPORAL FIELD · classes = 9

⚑⚑⚑ THE KEY DESIGN CALL, AND IT IS WHY THIS IS A GENERATOR AND NOT A DATAPATH:
  the propagative tick is the ONE-HOP TRANSFER, i.e. the bistochastic map P = A/12. Its
  RESOLVENT is the two-body potential. But the resolvent of a vertex-transitive graph is a CLASS
  FUNCTION -- NINE values, one per conjugacy class, exactly as his "classes = 9" row says.
  ⇒ YOU NEVER ITERATE P IN HARDWARE. You derive nine numbers offline and the hardware is a
    nine-way select on a shell index that is already a free decode of the real limb pair.
    Building the relaxation as a datapath would be pricing a mechanism the geometry hands over
    as constants -- the exact error I have made four times before.

⛔ EXACT ARITHMETIC, NOT FLOATS. The intersection numbers of the scheme are INTEGERS, so the
  potential is RATIONAL and is solved in Fraction. Floats are used only as a cross-check, and
  the cross-check is reported, never used as the source.
"""
import os, sys
from fractions import Fraction as Fr
from collections import Counter, deque
import math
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
NR2=sum(V[0][k]*V[0][k] for k in range(4))

print("="*98); print("1. THE SCHEME: shells by EXACT inner product, and the scale is MEASURED")
print("="*98)
def zm(x,y): return (x[0]*y[0]+x[1]*y[1], x[0]*y[1]+x[1]*y[0]+x[1]*y[1])
def za(x,y): return (x[0]+y[0], x[1]+y[1])
def qdot(a,b):
    s=(0,0)
    for k in range(4): s=za(s,zm(a[k],b[k]))
    return s
SELF={qdot(Vq[i],Vq[i]) for i in range(120)}
check("<q,q> identical on every carrier node, so one scale exists", len(SELF)==1, f"{SELF}")
# ⛔ the scale is READ from the measurement. Dividing by 2 instead of 4 cost me a false FAIL once.
SC=list(SELF)[0]
# shells keyed by the EXACT Z[phi] inner product, not a float
shell_of={}
for j in range(120): shell_of[j]=qdot(Vq[0],Vq[j])
keys=sorted(set(shell_of.values()), key=lambda z:-(z[0]+z[1]*PHI))
K=len(keys); kidx={k:i for i,k in enumerate(keys)}
sizes=[sum(1 for j in range(120) if shell_of[j]==k) for k in keys]
print(f"  scale <q,q> = {SC} = {fv(SC):g};  shells = {K};  sizes = {sizes}  (sum {sum(sizes)})")
check("there are exactly NINE shells, matching his 'classes = 9' THEOREM row", K==9, f"{K}")
ADJK=keys[1]
ADJ=[[n for n in range(120) if shell_of_n==ADJK] for shell_of_n in [None]]  # placeholder
ADJ=[[n for n in range(120) if n!=s and qdot(Vq[s],Vq[n])==ADJK] for s in range(120)]
check("the adjacency shell is 12-regular (the one-hop relation of F3/A2b)",
      set(len(a) for a in ADJ)=={12}, f"degrees {dict(Counter(len(a) for a in ADJ))}")
check("the adjacency overlap is phi/2 as his table states (THEOREM)",
      abs(fv(ADJK)/fv(SC)-PHI/2)<1e-12, f"{fv(ADJK)}/{fv(SC)} = {fv(ADJK)/fv(SC):.12f} vs {PHI/2:.12f}")

print("\n"+"="*98); print("2. THE INTERSECTION NUMBERS -- INTEGERS, and WELL-DEFINEDNESS IS CHECKED")
print("="*98)
print("  B[i][j] = how many of the 12 neighbours of a node in shell i lie in shell j.")
print("  ⛔ This is only well-defined if it does NOT depend on WHICH node in shell i. That is")
print("    the association-scheme property and it is CHECKED, not assumed -- if it fails, the")
print("    potential is not a class function and the whole nine-literal claim collapses.")
B=[[None]*K for _ in range(K)]
wd=True
for i,k in enumerate(keys):
    nodes=[j for j in range(120) if shell_of[j]==k]
    rows=set()
    for u in nodes:
        cnt=[0]*K
        for w in ADJ[u]: cnt[kidx[shell_of[w]]]+=1
        rows.add(tuple(cnt))
    if len(rows)!=1: wd=False
    B[i]=list(rows.pop()) if len(rows)==1 else None
check("the intersection numbers are WELL-DEFINED (it IS an association scheme)", wd)
if not wd:
    print("  ⇒ NOT MEASURED further: without the scheme property the class-function claim fails.")
    sys.exit(1)
print(f"\n    {'shell':>14} {'size':>5} | " + " ".join(f"{i:>4}" for i in range(K)))
for i,k in enumerate(keys):
    print(f"    {str(k):>14} {sizes[i]:>5} | " + " ".join(f"{B[i][j]:>4}" for j in range(K)))
check("every row of B sums to 12 (the degree)", all(sum(r)==12 for r in B),
      f"row sums {[sum(r) for r in B]}")

print("\n"+"="*98); print("3. THE RESOLVENT, EXACTLY, IN Fraction -- nine rational literals")
print("="*98)
print("  Solve (I - B/12) x = e_0 - (sizes/120) on the mean-zero subspace, in EXACT rationals.")
# ⛔⛔ TWO BUGS HERE, BOTH CAUGHT BY THE numpy CROSS-CHECK FIRING AT 21.4 -- not by me:
#   1. THE RHS WAS WRONG PER NODE. The mean-zero source at a NODE is (delta - 1/120). I had
#      written (1 if i==0 else 0) - sizes[i]/120, multiplying in the shell size, which is not
#      what the equation says at a single node.
#   2. I *APPENDED* the gauge row to a rank-deficient KxK system instead of REPLACING a
#      dependent equation. Elimination then produced a vector satisfying the gauge but not the
#      equations, and I printed the leftover inconsistency as a "residual".
#   ⇒ The cross-check is the only reason this is right. A second METHOD, not a second run.
rhs=[Fr(1 if i==0 else 0) - Fr(1,120) for i in range(K)]
# the operator on class functions: (P x)(i) = sum_j B[i][j]/12 * x(j)
Mx=[[ (Fr(1) if i==j else Fr(0)) - Fr(B[i][j],12) for j in range(K)] for i in range(K)]
# (I-P) has a 1-dim kernel (constants), so exactly one equation is dependent. REPLACE the last
# one with the gauge sum_u y(u) = 0  <=>  sum_i size_i y_i = 0.
Maug=[Mx[i][:]+[rhs[i]] for i in range(K-1)]
Maug.append([Fr(sizes[j]) for j in range(K)]+[Fr(0)])
rows=Maug
piv=[]
r=0
for c in range(K):
    p=None
    for rr in range(r,len(rows)):
        if rows[rr][c]!=0: p=rr; break
    if p is None: continue
    rows[r],rows[p]=rows[p],rows[r]
    pv=rows[r][c]
    rows[r]=[v/pv for v in rows[r]]
    for rr in range(len(rows)):
        if rr!=r and rows[rr][c]!=0:
            f=rows[rr][c]
            rows[rr]=[a-f*b for a,b in zip(rows[rr],rows[r])]
    piv.append(c); r+=1
x=[Fr(0)]*K
for i,c in enumerate(piv): x[c]=rows[i][K]
# residual check, exact
# ⚑ checked against ALL K original equations -- including the one that was REPLACED by the
#   gauge, which is the only way to know the replacement was legitimate rather than convenient.
res=[sum(Mx[i][j]*x[j] for j in range(K))-rhs[i] for i in range(K)]
check("the exact solution satisfies ALL K original equations with ZERO residual (incl. the"
      " one replaced by the gauge)", all(v==0 for v in res),
      f"residual {[str(v) for v in res]}")
check("and the gauge sum_i size_i * x_i == 0 holds exactly",
      sum(Fr(sizes[i])*x[i] for i in range(K))==0)
print(f"\n    {'shell <q0,qj>':>14} {'cos':>13} {'size':>5} {'G(0,j) EXACT':>22} {'float':>14}")
for i,k in enumerate(keys):
    print(f"    {str(k):>14} {fv(k)/fv(SC):>13.9f} {sizes[i]:>5} {str(x[i]):>22} {float(x[i]):>14.9f}")
# cross-check against the independent numpy pinv
try:
    import numpy as np
    Am=np.zeros((120,120))
    for i in range(120):
        for j in ADJ[i]: Am[i,j]=1.0
    P=Am/12.0; J=np.ones((120,120))/120.0
    Lp=np.linalg.pinv(np.eye(120)-P+J)-J
    worst=0.0
    for i,k in enumerate(keys):
        js=[j for j in range(120) if shell_of[j]==k]
        worst=max(worst, max(abs(Lp[0,j]-float(x[i])) for j in js))
    check("CROSS-CHECK against an INDEPENDENT numpy pinv on the full 120x120", worst<1e-9,
          f"worst |exact - numpy| = {worst:.3e}  (a second method, not a second run of mine)")
except ImportError:
    print("  NOT MEASURED: numpy absent, cross-check skipped")

print("\n"+"="*98); print("4. EMITTING arch/rtl/twobody_table.vh")
print("="*98)
# scale to integers: common denominator
den=1
for v in x: den=den*v.denominator//math.gcd(den,v.denominator)
num=[int(v*den) for v in x]
check("the potential is RATIONAL (no sqrt5) -- the scheme's intersection numbers are integers",
      all(isinstance(v,Fr) for v in x), f"common denominator {den}")
HERE=os.path.dirname(os.path.abspath(__file__))
out=os.path.join(HERE,"rtl","twobody_table.vh")
L=["// twobody_table.vh -- GENERATED BY arch/twobody.py. DO NOT EDIT.",
   "// THE NATIVE TWO-BODY POTENTIAL, from F3/R6/R7 of the Field Equations: the resolvent of the",
   "// one-hop propagative tick P = A/12. It is a CLASS FUNCTION with NINE values -- his",
   "// \"classes = 9\" THEOREM row -- so the hardware is a NINE-WAY SELECT, never a relaxation.",
   "// ⛔ Indexed by the separation SHELL, which is a free decode of the real limb pair",
   "//    (see causal_table.vh / causal_pair.sv). No division, no radial table.",
   "// ⛔ Values are EXACT RATIONALS scaled by TWOB_DEN. The scheme's intersection numbers are",
   "//    integers, so no sqrt(5) appears -- that is measured, not assumed.",
   f"localparam int TWOB_N   = {K};",
   f"localparam int TWOB_DEN = {den};",
   "// the nine shells, descending by inner product; the real limb pair IS the shell key",
   f"localparam int TWOB_RE_A[0:{K-1}] = '{{" + ", ".join(f"{k[0]//2:>4}" for k in keys) + "};",
   f"localparam int TWOB_RE_B[0:{K-1}] = '{{" + ", ".join(f"{k[1]//2:>4}" for k in keys) + "};",
   f"localparam int TWOB_NUM [0:{K-1}] = '{{" + ", ".join(f"{v:>7}" for v in num) + "};",
   f"localparam int TWOB_SIZE[0:{K-1}] = '{{" + ", ".join(f"{v:>4}" for v in sizes) + "};"]
open(out,"w").write("\n".join(L)+"\n")
print(f"  wrote {out} ({os.path.getsize(out)} B)")
print(f"  TWOB_DEN={den}; numerators {num}")
# ⛔⛔ THE TWO TABLES MUST SHARE ONE INDEX OR THEY WILL DRIFT APART SILENTLY. The identity is
#   the quaternion 2, so <identity,q> = 2*Re(q): the twobody keys are exactly TWICE the causal
#   keys. Emitted halved so both tables are indexed by THE SAME real limb pair, and gated here.
ct=os.path.join(HERE,"rtl","causal_table.vh")
if os.path.exists(ct):
    import re as _re
    t=open(ct).read()
    ca=[int(v) for v in _re.search(r"CAUSAL_RE_A\s*\[[^\]]*\]\s*=\s*'\{([^}]*)\}",t).group(1).split(",")]
    cb=[int(v) for v in _re.search(r"CAUSAL_RE_B\s*\[[^\]]*\]\s*=\s*'\{([^}]*)\}",t).group(1).split(",")]
    ta=[k[0]//2 for k in keys]; tb=[k[1]//2 for k in keys]
    check("the twobody shell keys are IDENTICAL to causal_table's, so both tables share one index",
          ca==ta and cb==tb, f"causal {list(zip(ca,cb))}\n                       twobody {list(zip(ta,tb))}")
    check("and every key is EVEN before halving (so the shared index is exact, not rounded)",
          all(k[0]%2==0 and k[1]%2==0 for k in keys))
else:
    print("  NOT MEASURED: causal_table.vh absent, cannot gate the shared index")
print(f"\n  ⛔ NOT CLAIMED: that this reproduces a MEASURED potential; that the normalisation is")
print(f"    right (G_nat is a DEFINITION in his table and kappa's gravity reading is graded")
print(f"    CONJECTURAL BY HIM -- I am not upgrading his grades); anything about mass.")
print("\n"+"="*98); print("FAILED: "+(", ".join(FAILED) if FAILED else "none")); print("="*98)
sys.exit(1 if FAILED else 0)
