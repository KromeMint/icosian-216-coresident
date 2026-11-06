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
# INJECTION CHECK -- rewritten 061525Z after Jip caught that the console did not enforce
# the single-tick injection this oracle assumes.
#
#   python3 check_silicon.py DUMP --mode ab --inject GP SLOT VAL [--ticks N]
#
# ⛔⛔ THE CONTRACT, and the RTL enforces it so the two cannot drift:
#   A VIO commit takes MILLISECONDS -- ~5,000,000 cycles at 100 MHz -- so NOTHING the host
#   asserts can last one cycle. Holding a raw inject probe high re-forces the target node
#   every cycle: the label never leaves as a POINT perturbation, a copy departs on every
#   tick, and inj_val smears along the whole orbit segment. This oracle predicts exactly ONE
#   overridden node, so the mismatch would have looked like a hardware fault.
#   ⇒ `ring216_inj` edge-detects run_go, runs EXACTLY run_n ticks, and fires the override on
#     tick 1 ONLY. September's proven shape (`perm_cpu_top.sv`): the host holds a level, the
#     FABRIC decides when to stop, and the tick count is READ BACK (`ticks_done`) so the host
#     MEASURES it rather than assuming.
#
#   AFTER A RUN OF N TICKS WITH inj_arm HIGH:
#       background state = P^N (seed)
#       injected label   = at node P^(N-1) (x0)
#   because the override lands POST-TICK on tick 1 and then rides N-1 further ticks.
#
# ⛔ NO FREE SENTINEL: all 128 codes appear in the baked seed (measured). 99, 102 and 119 each
#    appear exactly ONCE -- 99 natively at gp=99 slot=0, which is NOT an injectable site. So an
#    injection of 99 must take its count 1 -> 2. That is the smoke test; the state match below
#    is the real one.
# ⛔ USE A 180-CYCLE SITE. P^90 fixes every 30- and 90-cycle node, so injecting there leaves the
#    j/j+90 degeneracy intact. Verified: slot 5 (30-cycle) -> DEGENERATE {11,101};
#    slot 2 (180-cycle) -> PASS, unique among 180.
if "--inject" in sys.argv:
    i = sys.argv.index("--inject")
    gp0, slot0, val0 = int(sys.argv[i+1]), int(sys.argv[i+2]), int(sys.argv[i+3])
    NT = int(sys.argv[sys.argv.index("--ticks")+1]) if "--ticks" in sys.argv else None
    x0 = gp0*120 + slot0
    print(f"\n=== INJECTION CHECK: val {val0} at gp={gp0} slot={slot0} (node {x0})"
          + (f", ticks N={NT} (commanded, and ticks_done must agree)" if NT is not None else ", N unknown") + " ===")
    nat = sum(1 for n in range(216*120) if seed_at(n//120, n%120) == val0)
    obs_ct = sum(1 for v in obs.values() if v == val0)
    print(f"  value {val0}: natively {nat}x in the full seed, observed {obs_ct}x in this dump")
    if len(obs) == 216*120:
        print(f"  SMOKE: {'PASS' if obs_ct in (nat, nat+1) else 'FAIL -- write did not land, or landed more than once'}"
              f"  (expect {nat+1}, or {nat} if it overwrote its own twin)")
    else:
        print("  (partial dump -- occurrence count not conclusive)")

    def predict(N):
        """background = P^N(seed); injected at P^(N-1)(x0). Returns {node: value}."""
        back = list(range(len(P)))
        for _ in range(N): back = [Pinv[y] for y in back]   # back[y] = P^-N(y)
        tgt = x0
        for _ in range(max(N-1, 0)): tgt = P[tgt]
        return back, tgt

    def check(N):
        back, tgt = predict(N)
        bad = []
        for y in obs:
            exp = val0 if y == tgt else seed_at(back[y]//120, back[y]%120)
            if obs[y] != exp: bad.append((y, obs[y], exp))
        return bad, tgt

    if NT is not None:
        bad, tgt = check(NT)
        print(f"  predicted: background P^{NT}(seed), label {val0} at node {tgt} "
              f"(gp={tgt//120} slot={tgt%120})")
        if not bad:
            print(f"  INJECT VERDICT: PASS at the COMMANDED N={NT} -- "
                  f"label transported {NT-1} ticks, gp={gp0} -> gp={tgt//120}")
        else:
            print(f"  INJECT VERDICT: FAIL at N={NT} -- {len(bad)} mismatching nodes")
            for y, got, exp in bad[:6]:
                print(f"     gp={y//120:3d} slot={y%120:3d}  observed {got:3d}  expected {exp:3d}")
            smear = sum(1 for y, got, exp in bad if got == val0)
            if smear > 1:
                print(f"  ⇒ {smear} of the mismatches hold {val0}. THAT IS THE SMEAR SIGNATURE: the")
                print(f"    override was held across many cycles instead of one. Check inj_arm is a")
                print(f"    LEVEL that the fabric converts to a single pulse, and that ticks_done")
                print(f"    read back {NT}.")
            hits = [n for n in range(1, order+1) if not check(n)[0]]
            if hits:
                print(f"  ⇒ but it DOES match at N={hits[:6]} -- the engine ran a different number of")
                print(f"    ticks than commanded. Trust ticks_done over the command.")
    else:
        hits = [(n, check(n)[1]) for n in range(1, order+1) if not check(n)[0]]
        if len(hits) == 1:
            N, tgt = hits[0]
            print(f"  INJECT VERDICT: PASS -- unique N={N} of {order}; label at node {tgt} "
                  f"(gp={tgt//120} slot={tgt%120}), transported {N-1} ticks from gp={gp0}")
        elif not hits:
            print(f"  INJECT VERDICT: NO MATCH for any N in 1..{order}")
        else:
            print(f"  INJECT VERDICT: DEGENERATE -- N in {[h[0] for h in hits[:8]]}. "
                  f"Use a 180-cycle injection site.")
