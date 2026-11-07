#!/usr/bin/env python3
"""verify_216.py -- every mathematical claim in THE_216_MACHINE_AND_ITS_BENCHMARKS.md and
H30_HANDOFF_ANSWERS.md, from the model tables, in one run. No RTL, no Vivado.

  python3 analysis/verify_216.py [--seams seams4_h6.json]

Reads (from icosian-lattice-computer, hashes in checkpoints/PROVENANCE.md):
  plate1/coupled_routes.json       108 local + 12 cross tick edges
  sim/generated/perm.hex           the native tick C on 120 slots
  sim/generated/machine_init.hex   120 vertices x 9 words, halved golden units

Checks, each printing OBSERVED values and a verdict:
  1  seam edge sets: disjointness, H6-fiber alignment
  2  H1: slot(P(x)) == C(slot(x)) exhaustively, all modes
  3  order, cycle census, node share
  4  P^30 as a sheet map: slot preservation, order, plates visited
  5  the three midpoint predicates, kept distinct
  6  reach families
  7  right-H6 equivariance: N_fail = #{x : P(R~(x)) != R~(P(x))}
  8  joint orbits of <P^30, R~>: direct product or constrained
"""
import json, sys, os, argparse
from collections import Counter
from math import gcd

ICOS = os.path.expanduser("~/icosian-lattice-computer")
HERE = os.path.dirname(os.path.abspath(__file__))
SEAMS = os.path.join(os.path.dirname(HERE), "seams4_h6.json")
if "--seams" in sys.argv: SEAMS = sys.argv[sys.argv.index("--seams")+1]

R = json.load(open(f"{ICOS}/plate1/coupled_routes.json"))
DEST = {s: d for s, d in R["local"]}
for s, d in R["cross"]: DEST[s] = d
C = [int(x, 16) for x in open(f"{ICOS}/sim/generated/perm.hex").read().split()]
TOK = open(f"{ICOS}/sim/generated/machine_init.hex").read().split()
s16 = lambda v: v - 65536 if v >= 32768 else v
MEM = [s16(int(t, 16)) for t in TOK]
S = json.load(open(SEAMS))
S1, S2, S3, S4 = (set(S[k]) for k in ("SEAM1", "SEAM2", "SEAM3", "SEAM4"))

def gmul(x, y):
    a, b = x; c, d = y
    return (a*c + b*d, a*d + b*c + b*d)
def qmul(p, q):
    (pw,px,py,pz), (qw,qx,qy,qz) = p, q
    neg = lambda t: (-t[0], -t[1])
    add = lambda u,v: (u[0]+v[0], u[1]+v[1])
    w = add(add(gmul(pw,qw), neg(gmul(px,qx))), add(neg(gmul(py,qy)), neg(gmul(pz,qz))))
    x = add(add(gmul(pw,qx), gmul(px,qw)), add(gmul(py,qz), neg(gmul(pz,qy))))
    y = add(add(gmul(pw,qy), neg(gmul(px,qz))), add(gmul(py,qw), gmul(pz,qx)))
    z = add(add(gmul(pw,qz), gmul(px,qy)), add(neg(gmul(py,qx)), gmul(pz,qw)))
    return [w,x,y,z]
V   = [[(MEM[i*9+2*c], MEM[i*9+2*c+1]) for c in range(4)] for i in range(120)]
IDX = {tuple(v): i for i, v in enumerate(V)}
def halve(q):
    out = []
    for a, b in q:
        if a % 2 or b % 2: return None
        out.append((a//2, b//2))
    return out
G5 = [(0,-1),(-1,0),(1,-1),(0,0)]          # from golden_qmul_lc.sv, halved units
G6 = [(1,0),(0,-1),(0,0),(1,-1)]           # from golden_qmul_rc.sv
def action(gen, side):
    out = []
    for i in range(120):
        r = qmul(gen, V[i]) if side == "L" else qmul(V[i], gen)
        h = halve(r)
        out.append(IDX[tuple(h)] if h and tuple(h) in IDX else -1)
    return out
R6, L6 = action(G6, "R"), action(G6, "L")

def cycles(p):
    seen = [False]*len(p); out = []
    for i in range(len(p)):
        if seen[i]: continue
        o = []; x = i
        while not seen[x]: seen[x] = True; o.append(x); x = p[x]
        out.append(o)
    return out
def build_rtl(cell):
    """⛔⛔ THE POINT OF THIS ADDITION. Every result this script printed described the
    JSON MODEL, not the hardware -- which is exactly how M09 survived: `verify_216.py`
    validated the model against itself and a 25,920-node silicon dump was needed to find
    that the two disagreed. A model not parsed from the artifact under test is a second
    opinion, not an oracle.
    `perm_from_rtl.py` parses the RTL with always_comb last-write-wins semantics.
    MEASURED difference, cell6_inj.sv vs this JSON model (mode AB):
        RTL   {30: 648,          180: 36}   684 orbits
        JSON  {30: 540, 90: 36,  180: 36}   612 orbits   -- 5.00% of nodes differ
    And cell6_fwd_inj.sv (M16, now on silicon) MATCHES the JSON model."""
    sys.path.insert(0, HERE)
    from perm_from_rtl import build as _b
    pull = _b(cell)                      # pull map: pull[dest] = src
    if any(v is None for v in pull):
        sys.exit("⛔ the RTL oracle has undriven nodes")
    push = [0]*len(pull)
    for d, sr in enumerate(pull):
        push[sr] = d                     # this script's P is a PUSH map
    return push

def build(mode):
    NP = 216; P = [0]*(NP*120)
    for p in range(NP):
        pl, ce, bk = p % 6, (p//6) % 6, p//36
        g = ce + 6*bk
        for s in range(120):
            d = DEST[s]; q = p
            if   s in S1:                        q = ((pl+1) % 6) + 6*ce + 36*bk
            elif s in S2 and mode in ("B","AB"): q = pl + 6*((ce+1) % 6) + 36*bk
            elif s in S3 and mode in ("A","AB"):
                g2 = (g+1) % 36;                 q = pl + 6*(g2 % 6) + 36*(g2//6)
            elif s in S4 and mode in ("B","AB"): q = pl + 6*ce + 36*((bk+1) % 6)
            P[p*120+s] = q*120 + d
    return P
dec  = lambda n: (n//120//36, (n//120//6) % 6, (n//120) % 6)   # (blk, cell, plate)
ANTI = lambda s: 119 - s
Rt   = lambda x: (x//120)*120 + R6[x % 120]

print(f"seams: {SEAMS}\n")
print("1. SEAM EDGE SETS")
fib = {n: i for i, f in enumerate(cycles(R6)) for n in f}
dis = all(a.isdisjoint(b) for i,a in enumerate((S1,S2,S3,S4)) for b in (S1,S2,S3,S4)[i+1:])
print(f"   pairwise disjoint {dis}   slots used {len(S1|S2|S3|S4)} of 120")
print(f"   R_g6 commutes with C: {all(C[R6[i]]==R6[C[i]] for i in range(120))}   "
      f"L_g6: {all(C[L6[i]]==L6[C[i]] for i in range(120))}")
for nm, ss in (("SEAM1",S1),("SEAM2",S2),("SEAM3",S3),("SEAM4",S4)):
    d = Counter(fib[s] for s in ss)
    print(f"   {nm}: {len(d)} right-H6 fibers, counts {sorted(d.values())}, "
          f"whole fibers {sum(1 for v in d.values() if v==6)}")
ap = argparse.ArgumentParser()
ap.add_argument("--rtl", metavar="CELL",
                help="verify the RTL instead of the JSON model, e.g. cell6_inj.sv or "
                     "cell6_fwd_inj.sv. THIS IS THE ORACLE; the JSON is a second opinion.")
ap.add_argument("--seams", default=None)
_a, _ = ap.parse_known_args()
MODES = [f"RTL:{_a.rtl}"] if _a.rtl else ["A","B","AB"]
for mode in MODES:
    P = build_rtl(_a.rtl) if _a.rtl else build(mode)
    N = len(P); orbs = cycles(P)
    cnt = Counter(len(o) for o in orbs); order = 1
    for l in cnt: order = order*l//gcd(order, l)
    pk = lambda x,k: [x := P[x] for _ in range(k)][-1] if k else x
    print(f"\n=== MODE {mode} ===")
    print(f"2. H1  slot(P(x))==C(slot(x)) failures: "
          f"{sum(1 for x in range(N) if (P[x]%120)!=C[x%120])} / {N}")
    print(f"3. bijection {sorted(P)==list(range(N))}  ORDER {order}  cycles {dict(sorted(cnt.items()))}")
    for l in sorted(cnt):
        print(f"      len {l:3d}: {cnt[l]:4d} cycles = {cnt[l]*l:6d} nodes = {100*cnt[l]*l/N:5.1f}%")
    for l in sorted(cnt):
        pop = [o for o in orbs if len(o)==l]; mem = sum(len(o) for o in pop); h = l//2
        keep = sum(1 for o in pop for x in o if (pk(x,30)%120)==(x%120))
        sh   = Counter(len({pk(o[0],30*k)//120 for k in range(max(1,l//30))}) for o in pop)
        a = sum(1 for o in pop for x in o if pk(x,h)==x)
        b = sum(1 for o in pop for x in o if (pk(x,h)%120)==(x%120) and (pk(x,h)//120)!=(x//120))
        c = sum(1 for o in pop for x in o if (pk(x,h)%120)==ANTI(x%120))
        print(f"4/5.  len {l:3d}: P^30 slot-kept {keep}/{mem}  sheets {dict(sh)}  "
              f"mid t={h:3d}: (a){a} (b){b} (c){c}")
    fam = Counter((len({dec(n)[0] for n in o}), len({dec(n)[1] for n in o}),
                   len({dec(n)[2] for n in o})) for o in orbs)
    print(f"6. reach families {dict(sorted(fam.items()))}")
    bad = [x for x in range(N) if P[Rt(x)] != Rt(P[x])]
    print(f"7. right-H6 equivariance N_fail = {len(bad)}"
          + (f"   severed fibers = N_fail/(216*2) = {len(bad)//432}" if bad else "   EQUIVARIANT"))
    S30 = [pk(x,30) for x in range(N)]
    vis = [False]*N; rows = Counter(); plen = {}
    for o in orbs:
        for z in o: plen[z] = len(o)
    for i in range(N):
        if vis[i]: continue
        st = [i]; orb = set()
        while st:
            x = st.pop()
            if x in orb: continue
            orb.add(x); vis[x] = True
            st += [S30[x], Rt(x)]
        rows[(plen[i], len(orb))] += 1
    for (l, sz), k in sorted(rows.items()):
        m = l//30
        print(f"8.    P-len {l:3d} (S order {m}) -> joint orbit {sz:3d}  x{k:4d}  "
              f"max {m*6:3d}  {'DIRECT PRODUCT' if sz==m*6 else 'CONSTRAINED'}")
