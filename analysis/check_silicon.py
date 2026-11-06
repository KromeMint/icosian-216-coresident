#!/usr/bin/env python3
"""check_silicon.py -- compare a KV260 dump from hw_console.tcl against the model.

  python3 analysis/check_silicon.py DUMPFILE [--mode ab|a|b]

TWO INDEPENDENT CHECKS:

 1. THE SEED (for a HWMODE=dump capture, enable=0). cell6_4.sv bakes
        sq[p*120+k] = k==0 -> gp % 128 ;  k==1 -> gp // 128 ;  else ((k*37)+11) % 128
    with gp = 216*blk/36... i.e. gp = blk*36 + cell*6 + plate.
    ⛔ SLOTS 2..119 ARE IDENTICAL ON EVERY PLATE. Only slots 0 and 1 carry the plate
      identity, so only they can detect a plate-addressing fault. This script reports the
      two populations SEPARATELY and refuses to call a pass on the undiscriminating one
      alone.

 2. THE TICK (for a HWMODE=tick capture). T is uncontrolled, but the machine permutation
    has finite order, so the observed state must equal seed composed with P^-j for exactly
    one j in 0..order-1. Reports the matching j, or NO MATCH, or -- the interesting
    failure -- MORE THAN ONE match, which would mean the readout is degenerate.
"""
import sys, os, json
from collections import Counter
from math import gcd

ICOS = os.path.expanduser("~/icosian-lattice-computer")
HERE = os.path.dirname(os.path.abspath(__file__))
dump = sys.argv[1]
mode = sys.argv[sys.argv.index("--mode")+1] if "--mode" in sys.argv else "ab"

R = json.load(open(f"{ICOS}/plate1/coupled_routes.json"))
DEST = {s: d for s, d in R["local"]}
for s, d in R["cross"]: DEST[s] = d
S = json.load(open(os.path.join(os.path.dirname(HERE), "seams4_h6.json")))
S1, S2, S3, S4 = (set(S[k]) for k in ("SEAM1", "SEAM2", "SEAM3", "SEAM4"))

def build(mode):
    NP = 216; P = [0]*(NP*120)
    for p in range(NP):
        pl, ce, bk = p % 6, (p//6) % 6, p//36
        g = ce + 6*bk
        for s in range(120):
            d = DEST[s]; q = p
            if   s in S1:                        q = ((pl+1) % 6) + 6*ce + 36*bk
            elif s in S2 and mode in ("b","ab"): q = pl + 6*((ce+1) % 6) + 36*bk
            elif s in S3 and mode in ("a","ab"):
                g2 = (g+1) % 36;                 q = pl + 6*(g2 % 6) + 36*(g2//6)
            elif s in S4 and mode in ("b","ab"): q = pl + 6*ce + 36*((bk+1) % 6)
            P[p*120+s] = q*120 + d
    return P

def seed_at(gp, k):
    if k == 0: return gp % 128
    if k == 1: return gp // 128
    return ((k*37)+11) % 128

obs = {}
for line in open(dump):
    if line.startswith('#'): continue
    f = line.split()
    if len(f) < 6: continue
    blk, cell, plt, s, _, v = int(f[0]), int(f[1]), int(f[2]), int(f[3]), f[4], int(f[5])
    obs[(blk*36 + cell*6 + plt)*120 + s] = v
print(f"dump: {dump}\nreads: {len(obs)}  mode: {mode}")
if not obs: sys.exit("EMPTY DUMP")

# ---- CHECK 1: the seed
disc = [(n,v) for n,v in obs.items() if n % 120 in (0,1)]       # discriminating
flat = [(n,v) for n,v in obs.items() if n % 120 not in (0,1)]   # undiscriminating
for label, pop in (("slots 0-1  (PLATE-DISCRIMINATING)", disc), ("slots 2-119 (same every plate)", flat)):
    if not pop: print(f"  {label}: NOT SAMPLED"); continue
    bad = [(n,v) for n,v in pop if v != seed_at(n//120, n%120)]
    print(f"  {label}: {len(pop)-len(bad)}/{len(pop)} match" + ("" if bad else "  OK"))
    for n,v in bad[:5]:
        print(f"     MISMATCH gp={n//120} slot={n%120} observed={v} expected={seed_at(n//120,n%120)}")
if disc:
    nb = sum(1 for n,v in disc if v != seed_at(n//120,n%120))
    print(f"\nSEED VERDICT: {'PASS -- addressing and seed both confirmed' if nb==0 else f'FAIL -- {nb} discriminating mismatches'}")
else:
    print("\nSEED VERDICT: NOT PROVEN -- slots 0/1 were not sampled, so addressing is untested")

# ---- CHECK 2: the tick
P = build(mode)
cnt = Counter()
seen = [False]*len(P)
for i in range(len(P)):
    if seen[i]: continue
    l = 0; x = i
    while not seen[x]: seen[x]=True; x=P[x]; l+=1
    cnt[l]+=1
order = 1
for l in cnt: order = order*l//gcd(order,l)
print(f"\nmodel permutation order = {order}   (cycles {dict(sorted(cnt.items()))})")

Pinv = [0]*len(P)
for x,y in enumerate(P): Pinv[y] = x
cur = list(range(len(P)))        # cur[y] = P^-j (y)
hits = []
for j in range(order):
    if all(obs[y] == seed_at(cur[y]//120, cur[y]%120) for y in obs):
        hits.append(j)
    cur = [Pinv[cur[y]] for y in range(len(P))]
if len(hits) == 1:
    print(f"TICK VERDICT: PASS -- state equals seed composed with P^-{hits[0]}, uniquely among {order} candidates")
elif not hits:
    print(f"TICK VERDICT: NO MATCH among {order} candidates -- the observed state is not any power of P applied to the seed")
else:
    print(f"TICK VERDICT: DEGENERATE -- {len(hits)} candidates match ({hits[:8]}); the sampled set cannot distinguish phase")
    print("  ⇒ sample more coordinates, or include slots 0/1 which carry plate identity")

# ============================================================================
# INJECTION CHECK -- added 061510Z for work-order T5.
#   python3 check_silicon.py DUMP --mode ab --inject GP SLOT VAL
# Predicts: state = P^j(seed) with node P^j(x0) forced to VAL, x0 = GP*120+SLOT.
# Reports the unique j consistent with the whole dump, or NO MATCH.
#
# ⛔ THERE IS NO FREE SENTINEL: all 128 codes appear in the baked seed (measured).
#    Values 99, 102 and 119 appear EXACTLY ONCE each, so injecting one of those must
#    take its occurrence count from 1 to 2 -- that is the fast smoke test. The rigorous
#    test is the full predicted-state comparison below, which needs no rare value.
if "--inject" in sys.argv:
    i = sys.argv.index("--inject")
    gp0, slot0, val0 = int(sys.argv[i+1]), int(sys.argv[i+2]), int(sys.argv[i+3])
    x0 = gp0*120 + slot0
    print(f"\n=== INJECTION CHECK: val {val0} written at gp={gp0} slot={slot0} (node {x0}) ===")
    nat = sum(1 for n in range(216*120) if seed_at(n//120, n%120) == val0)
    obs_ct = sum(1 for v in obs.values() if v == val0)
    print(f"  value {val0} natively occurs {nat}x in the full seed; observed {obs_ct}x in this dump")
    if len(obs) == 216*120:
        print(f"  expected after a successful injection: {nat+1} (or {nat} if it overwrote its own twin)")
        print(f"  SMOKE: {'PASS' if obs_ct in (nat, nat+1) else 'FAIL -- the write did not land, or landed more than once'}")
    else:
        print("  (partial dump -- occurrence count is not conclusive; relying on state match)")
    cur = list(range(len(P)))
    hits = []
    for j in range(order):
        # predicted: seed pulled back j steps, then the injected node (advanced j) forced
        tgt = x0
        for _ in range(j): tgt = P[tgt]
        ok = True
        for y in obs:
            exp = val0 if y == tgt else seed_at(cur[y]//120, cur[y]%120)
            if obs[y] != exp: ok = False; break
        if ok: hits.append((j, tgt))
        cur = [Pinv[cur[y]] for y in range(len(P))]
    if len(hits) == 1:
        j, tgt = hits[0]
        print(f"  INJECT VERDICT: PASS -- state = P^{j}(seed) with node {tgt} "
              f"(gp={tgt//120} slot={tgt%120}) = {val0}, uniquely among {order} candidates")
        print(f"  ⇒ the injected label TRANSPORTED {j} ticks along the permutation, "
              f"from gp={gp0} to gp={tgt//120}")
    elif not hits:
        print(f"  INJECT VERDICT: NO MATCH among {order} candidates -- the dump is not "
              f"P^j(seed) with a single override. Either the write hit more than one node, "
              f"or the engine is not ticking the permutation we think it is.")
    else:
        print(f"  INJECT VERDICT: DEGENERATE -- {len(hits)} candidates match: {[h[0] for h in hits[:6]]}")
        print(f"  ⇒ sample more coordinates; include slots 0/1, which carry plate identity.")
