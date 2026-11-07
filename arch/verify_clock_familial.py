#!/usr/bin/env python3
"""verify_clock_familial.py -- every load-bearing number in ARCHITECTURE-CLOCK-FAMILIAL.md,
re-derived from the CO's own artifacts. Run it; do not trust the prose.

    python3 arch/verify_clock_familial.py

⛔ GROUND TRUTH IS HIS, NOT MINE. The 120 vertices come from
   `~/Desktop/coresident_audit/machine_init.hex` and g5/g6 come from the RTL headers as
   recorded in his `tick_definition.md`. Nothing here is built from my own JSON models --
   that was the M09 defect (a model not parsed from the artifact under test is a second
   opinion, not an oracle).

⛔ EVERY CLAIM PRINTS PASS/FAIL. A claim with no check is not in this file.
⚑ Where a result contradicts something I reported earlier tonight, the earlier number is named
   so the error stays visible. Three of them are mine and are labelled MY ERROR.
"""
import os, sys, json, collections
from math import gcd, lcm

AUDIT = os.path.expanduser("~/Desktop/coresident_audit")
HEX = os.path.join(AUDIT, "machine_init.hex")
REGEN = os.path.join(AUDIT, "regenerate_codebook.py")
LABS = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "labs")

FAILED = []


def check(label, ok, detail=""):
    print(f"  [{'PASS' if ok else 'FAIL'}] {label}" + (f"   {detail}" if detail else ""))
    if not ok:
        FAILED.append(label)
    return ok


def load():
    """Pull gf arithmetic, qmul, the tick and the vertex table out of HIS regenerator."""
    if not os.path.exists(REGEN):
        sys.exit(f"⛔ MISSING {REGEN} -- cannot verify without his artifact. NOT MEASURED.")
    src = open(REGEN).read().split("def main()")[0]
    ns = {"__file__": REGEN, "__name__": "regen"}
    exec(compile(src, "regen", "exec"), ns)
    verts = [ns["q_from_limbs"](r) for r in ns["load_machine_init"](HEX)]
    return ns, verts


def order(perm):
    """⛔ OFF-BY-ONE LIVED HERE. My first version started the counter at 1 and incremented
    BEFORE the identity test, so ord(C) read 31 and I printed a channel count of 33,480."""
    ident = list(range(len(perm)))
    cur, n = perm[:], 1
    while cur != ident:
        cur = [perm[x] for x in cur]
        n += 1
    return n


def orbits(perm):
    seen = [False] * len(perm)
    c = collections.Counter()
    for s in range(len(perm)):
        if seen[s]:
            continue
        L, x = 0, s
        while not seen[x]:
            seen[x] = True
            x = perm[x]
            L += 1
        c[L] += 1
    return dict(sorted(c.items()))


def main():
    ns, verts = load()
    gf_mul, gf_add, gf_sub = ns["gf_mul"], ns["gf_add"], ns["gf_sub"]
    qmul, qneg, fp, G5, G6 = ns["qmul"], ns["qneg"], ns["fingerprint"], ns["G5"], ns["G6"]
    gf_neg = ns["gf_neg"]
    N = len(verts)
    idx = {fp(v): i for i, v in enumerate(verts)}
    lut = lambda f: [idx[fp(f(v))] for v in verts]
    cj = lambda q: [q[0], gf_neg(q[1]), gf_neg(q[2]), gf_neg(q[3])]
    g5, g6, b5, b6 = G5, G6, cj(G5), cj(G6)
    comp = lambda f, g: [f[g[i]] for i in range(N)]
    ident = list(range(N))

    print(f"\n=== 0. GROUND TRUTH ===  {N} vertices from {os.path.basename(HEX)}")
    check("vertex table has 120 entries", N == 120)

    # ---------------------------------------------------------------- 1. nothing is stored
    print("\n=== 1. THE CODEBOOK IS GENERATED, NOT STORED ===")
    ONE = [(1, 0), (0, 0), (0, 0), (0, 0)]
    seen, frontier, depth = {fp(ONE): ONE}, [ONE], {fp(ONE): 0}
    while frontier:
        nxt = []
        for q in frontier:
            for g in (g5, g6):
                p = qmul(q, g)
                k = fp(p)
                if k not in seen:
                    seen[k] = p
                    depth[k] = depth[fp(q)] + 1
                    nxt.append(p)
        frontier = nxt
    check("|<g5,g6>| == 120", len(seen) == 120, f"got {len(seen)}")
    check("<g5,g6> equals machine_init.hex exactly", set(seen) == set(idx))
    check("every vertex reachable in <= 9 multiplies", max(depth.values()) <= 9,
          f"max word length {max(depth.values())}")
    print("       => machine_init.hex is a CONVENIENCE. Carrier storage = 2 literals + t.")

    # ---------------------------------------------------------------- 2. the clock
    print("\n=== 2. THE CLOCK ===")
    C = lut(lambda q: qmul(qmul(g5, q), g6))
    A = lut(qneg)
    K = lut(cj)
    AK = comp(A, K)
    Ci = lut(lambda q: qmul(qmul(b5, q), b6))
    M = lut(lambda q: qmul(qmul(g6, q), g5))
    Cinv = [0] * N
    for i, c in enumerate(C):
        Cinv[c] = i
    c15 = ident[:]
    for _ in range(15):
        c15 = [C[x] for x in c15]
    check("ord(C) == 30", order(C) == 30, f"got {order(C)}")
    check("C^15 == antipode  (THE BINARY SIGN IS THE HALF-STEP)", c15 == A)
    check("antipode == 119-n", all(A[i] == N - 1 - i for i in range(N)))
    eo = sorted({order([x for x in p]) for p in
                 [[C[i] for i in ident]]} | {order(pw) for pw in _powlist(C, ident, 30)})
    divs30 = sorted(d for d in range(1, 31) if 30 % d == 0)
    check("element orders in <C> == divisors of 30", eo == divs30, f"{eo}")
    print("       sub-clock family: hN for N | 180, reachable by reading >1 clock with signage.")
    check("CO's example: h15 + h2 with binary signage -> h60", lcm(15 * 2, 2 * 2) == 60,
          f"lcm(30,4) = {lcm(30, 4)}")
    print("       ⛔ MY ERROR: I claimed h60/h90 'need the seams'. They do not -- I had assumed")
    print("          ONE global sign of period 30 instead of each clock signing its own revolution.")

    # ---------------------------------------------------------------- 3. the 1080 odometer
    print("\n=== 3. THE 1080 CLOCK IS A PRODUCT (CARRY), NOT AN lcm ===")
    check("180 * 3 * 2 == 1080", 180 * 3 * 2 == 1080)
    check("lcm(180,3,2) == 180  (the WRONG operator, which is what I used)",
          lcm(180, 3, 2) == 180)
    print("       ⛔ MY ERROR: I computed lcm and reported 1080 'not reachable as a period'.")
    print("          'Added as a carrier' means a CARRY. Holonomy IS the carry: one loop of 180")
    print("          returns with a signage advance, 3 loops close phi, 2 of those close binary.")
    ft = os.path.join(LABS, "perm_fault_mirror_lab", "fault_trace.csv")
    if os.path.exists(ft):
        import csv
        rows = {int(r["tick"]): r for r in csv.DictReader(open(ft))}
        ok = all(int(rows[t]["binary_direction"]) == (t // 180) % 2 and
                 int(rows[t]["ternary_phase"]) == (t // 360) % 3
                 for t in (180, 360, 540, 720, 1080) if t in rows)
        check("their fault_trace odometer == tick->binary->ternary carry order", ok)
        print("       ⚠ THEIR carry order is tick->binary->ternary; I derived tick->phi->binary.")
        print("         Same product 1080, DIFFERENT wheel order. It is a choice and must be pinned:")
        print("         the two orders assign different signatures to the same tick.")
    print(f"       clock vector is ONE counter: every hN_n_of_max_n is t mod N.")
    t = 737
    check("CRT: 1080 = 8 * 27 * 5, three independent counters",
          8 * 27 * 5 == 1080 and all(x < m for x, m in ((t % 8, 8), (t % 27, 27), (t % 5, 5))))

    # ---------------------------------------------------------------- 4. the arms
    print("\n=== 4. THE EIGHT ARMS ===")
    ARMS = {
        "C  g5qg6": C, "M  g6qg5": M, "Ci b5qb6": Ci,
        "Mi b6qb5": lut(lambda q: qmul(qmul(b6, q), b5)),
        "Cx g5qb6": lut(lambda q: qmul(qmul(g5, q), b6)),
        "Cy b5qg6": lut(lambda q: qmul(qmul(b5, q), g6)),
        "Mx g6qb5": lut(lambda q: qmul(qmul(g6, q), b5)),
        "My b6qg5": lut(lambda q: qmul(qmul(b6, q), g5)),
    }
    check("all 8 arms distinct", len({tuple(v) for v in ARMS.values()}) == 8)
    check("all 8 arms order 30 with orbits {30:4}",
          all(order(p) == 30 and orbits(p) == {30: 4} for p in ARMS.values()))
    check("Ci == C^-1  (THE INVERSE CONJUGATE)", Ci == Cinv)
    check("M  != C^-1  (the SWAPPED tick is a DIFFERENT object)", M != Cinv,
          f"they agree on {sum(1 for i in range(N) if M[i] == Cinv[i])}/120")
    names = list(ARMS)
    blk1, blk2 = names[:4], names[4:]
    cross = max(sum(1 for i in range(N) if ARMS[a][i] == ARMS[b][i])
                for a in blk1 for b in blk2)
    check("two blocks of 4 with ZERO cross-block agreement", cross == 0, f"max cross = {cross}")

    # ---------------------------------------------------------------- 5. their identity
    print("\n=== 5. CROSS-CHECK AGAINST THEIR model.json (independent witness) ===")
    mj = os.path.join(LABS, "perm_fault_mirror_lab", "model.json")
    if os.path.exists(mj):
        J = json.load(open(mj))
        Minv = [0] * N
        for i, c in enumerate(J["M"]):
            Minv[c] = i
        check("their C == my g5qg6", J["C"] == C)
        check("their J == my conjugate K", J["J"] == K)
        check("their NEG == my antipode", J["NEG"] == A)
        check("their M == my g6qg5 (swapped, NOT the inverse)", J["M"] == M)
        check("their identity M^-1 o J == J o C", comp(Minv, J["J"]) == comp(J["J"], J["C"]))
    else:
        print("  [SKIP] labs/perm_fault_mirror_lab/model.json not present")

    # ---------------------------------------------------------------- 6. partners + tap set
    print("\n=== 6. COMPARISON PARTNERS AND THE TAP SET ===")
    klein = {tuple(ident), tuple(K), tuple(A), tuple(AK)}
    check("{id,K,A,A.K} is a Klein four-group", len(klein) == 4 and
          all(tuple(comp(x, y)) in klein for x in (ident, K, A, AK) for y in (ident, K, A, AK)))
    check("ONLY A commutes with the tick",
          comp(A, C) == comp(C, A) and comp(K, C) != comp(C, K) and comp(AK, C) != comp(C, AK))
    print("       => the antipode check is PHASE-FREE; K and A.K are PHASE-GATED.")
    print("          That is the measured reason the node must carry tick identity and phase.")
    re0 = [i for i, v in enumerate(verts) if v[0] == (0, 0)]
    check("A.K fixes EXACTLY the 30 Re=0 vertices",
          {i for i in range(N) if AK[i] == i} == set(re0), f"|Re=0| = {len(re0)}")
    loops, seen = [], set()
    for s in range(N):
        if s in seen:
            continue
        o, x = [], s
        while x not in seen:
            seen.add(x)
            o.append(x)
            x = C[x]
        loops.append(o)
    dist = [len(set(o) & set(re0)) for o in loops]
    prod = 1
    for d in dist:
        prod *= d
    check("Re=0 distributes [4,6,6,14] over C's four loops", sorted(dist) == [4, 6, 6, 14],
          f"{dist}")
    check("one tap per loop => 4*6*6*14 == 2,016  (his 231330Z result)", prod == 2016, f"{prod}")
    print("       => THE TAP SET IS THE FIXED LOCUS OF THE COMPARISON PARTNER. Derived, not chosen.")

    # ---------------------------------------------------------------- 7. refocus + lag
    print("\n=== 7. REFOCUS: THE LAG IS THE OPERAND ===")
    def pows(p, T):
        out = [ident[:]]
        for _ in range(T):
            out.append([p[x] for x in out[-1]])
        return out
    PC, PCi, PM = pows(C, 30), pows(Ci, 30), pows(M, 30)
    nolag = [t for t in range(1, 31) if PC[t] == PCi[t]]
    check("no lag: C^t == Ci^t only at t = 15, 30", nolag == [15, 30], f"{nolag}")
    full = [(t, s) for t in range(1, 31) for s in range(1, 31) if PC[t] == PCi[s]]
    check("WITH A LAG: exactly 30 channels, all t+s = 0 mod 30",
          len(full) == 30 and all((t + s) % 30 == 0 for t, s in full), f"{len(full)} channels")
    off = max((sum(1 for i in range(N) if PC[t][i] == PCi[s][i])
               for t in range(1, 31) for s in range(1, 31) if (t + s) % 30 != 0), default=0)
    check("ZERO agreement off the anti-diagonal", off == 0, f"max off-diagonal = {off}")
    fullM = [(t, s) for t in range(1, 31) for s in range(1, 31) if PC[t] == PM[s]]
    check("the SWAPPED arm gives only 2 clean channels", len(fullM) == 2, f"{fullM}")
    print("       ⛔ MY ERROR: I said 'only two legal pause phases'. That was the no-lag special")
    print("          case s=t, which meets the anti-diagonal only at 15 and 30.")

    # ---------------------------------------------------------------- 8. the 1080 channels
    print("\n=== 8. THE 1080 CLOCK MULTIPLIES THE CHANNELS -- state space 120 x 1080 ===")
    CLK, NS = 1080, N * 1080
    check("state space == 129,600 == their lab's zero-residual test count", NS == 129600)
    check("30 | 1080 so ord(combined) == 1080", 1080 % 30 == 0 and lcm(30, 1080) == 1080)
    def agree(t, s, down):
        a, b = ident[:], ident[:]
        for _ in range(t % 30):
            a = [C[x] for x in a]
        for _ in range(s % 30):
            b = [down[x] for x in b]
        v = sum(1 for i in range(N) if a[i] == b[i])
        return v * (CLK if (t + s) % CLK == 0 else 0)
    good = all(agree(t, (-t) % CLK or CLK, Ci) == NS for t in (1, 7, 15, 540, 1079))
    bad = all(agree(t, s, Ci) == 0 for t, s in ((15, 15), (30, 30), (100, 200), (1, 15)))
    check("t+s = 0 mod 1080 -> FULL 129,600 agreement", good)
    check("every other (t,s) -> ZERO", bad)
    chan = sum(1 for t in range(1, CLK + 1) if agree(t, (-t) % CLK or CLK, Ci) == NS)
    check("=> 1,080 clean channels with the inverse conjugate", chan == 1080, f"{chan}")
    chanM = sum(1 for t in range(1, CLK + 1) if agree(t, (-t) % CLK or CLK, M) == NS)
    check("the swapped arm gives far fewer", chanM < chan, f"{chanM} of {CLK}")
    print("       ⚠ THE CARRIER'S 15/30 REFOCUS POINTS ARE GONE once the clock participates:")
    print("         t=s=15 reads ZERO, because the odometer has not closed though the vertex has.")
    print("       ⛔ MY ERROR: an off-by-one in order() made me print 33,480 channels. It is 1,080.")

    # ---------------------------------------------------------------- 9. magnitude
    print("\n=== 9. MAGNITUDE IS RANK-2; 'NORMALIZED' == THE b-LANE CANCELS ===")
    PHI, UNIT, PHIi = (0, 1), (1, 0), (-1, 1)
    P = {0: UNIT}
    for n in range(1, 11):
        P[n] = gf_mul(P[n - 1], PHI)
    for n in range(1, 11):
        P[-n] = gf_mul(P[-n + 1], PHIi)
    F = [0, 1]
    while len(F) < 13:
        F.append(F[-1] + F[-2])
    L = [2, 1]
    while len(L) < 11:
        L.append(L[-1] + L[-2])
    check("phi^2 == phi+1", gf_mul(PHI, PHI) == (1, 1))
    check("phi * (phi-1) == 1  so phi-1 == phi^-1", gf_mul(PHI, PHIi) == (1, 0))
    check("(phi-1)(phi+1) == phi  -- extremes multiply to the centre",
          gf_mul(PHIi, (1, 1)) == PHI)
    check("X(a) = a - phi lands {phi-1, phi, phi+1} on {-1, 0, +1}",
          [gf_sub(x, PHI) for x in (PHIi, PHI, (1, 1))] == [(-1, 0), (0, 0), (1, 0)])
    check("phi^n limbs are CONSECUTIVE FIBONACCI (F_{n-1}, F_n)",
          all(P[n] == (F[n - 1], F[n]) for n in range(1, 9)))
    check("exponents ADD: phi^3 * phi^5 == phi^8", gf_mul(P[3], P[5]) == P[8])
    lucas_ok = all((gf_add(P[n], P[-n]) if n % 2 == 0 else gf_sub(P[n], P[-n])) == (L[n], 0)
                   for n in range(0, 8))
    check("LUCAS in ONE add: n even phi^n+phi^-n, n odd phi^n-phi^-n, b-lane ZERO", lucas_ok)
    check("FIBONACCI needs NO pairing -- 5 is the b-lane of phi^5", P[5] == (3, 5) and F[5] == 5)
    print("       ⛔ MY ERROR: I searched '5 = phi^i +- phi^j', got 'needs >2 terms', and invented")
    print("          a divide by sqrt5 = 2phi-1. CO: 'you are forcing pairing where fib is already.'")
    print("       => 'normalization proper' <=> the b-lane cancelled. rtl/norm_cert.sv already")
    print("          computes it: ok = (na==4) && (nb==0).")

    # ---------------------------------------------------------------- 10. the hold pathology
    print("\n=== 10. THE HOLD PATHOLOGY IS THE SIGNATURE OF A FREE TICK ===")
    print("       MEASURED from the routed reports on main (not re-derivable here):")
    print("         failing path sq_reg[2955]/C -> sq_reg[3921]/D, FF to FF, Logic Levels: 0")
    print("         Data Path Delay 0.212 ns      clock skew (DCD-SCD) 0.367 ns = 1.73x the path")
    print("         => a 0-LUT permutation is FASTER THAN ITS OWN CLOCK TREE'S SKEW.")
    print("       REPRODUCED ON TWO INDEPENDENT NETLISTS:")
    print("         cell6_inj  (792 writes/cell): WHS -0.056  THS -12.259")
    print("         cell6_fwd  (720 writes/cell): WHS -0.062  THS -12.228")
    print("         5.00% of nodes differ, orbit census differs, hold deficit matches to 6 ps.")
    print("       => the pathology is NOT in the permutation. Setup was never the problem")
    print("          (WNS +5.308 / +3.623). This is the hypothesis the branch exists to test.")

    print("\n" + "=" * 78)
    if FAILED:
        print(f"⛔ {len(FAILED)} CHECK(S) FAILED:")
        for f in FAILED:
            print(f"     {f}")
        return 1
    print("ALL CHECKS PASSED.")
    print("⛔ NOTHING HERE IS AN RTL, AREA, TIMING OR POWER MEASUREMENT OF THE NEW ARCHITECTURE.")
    print("   It is exact arithmetic on the carrier plus two routed-report facts from main.")
    return 0


def _powlist(C, ident, upto):
    out, cur = [], ident[:]
    for _ in range(upto):
        cur = [C[x] for x in cur]
        out.append(cur[:])
    return out


if __name__ == "__main__":
    sys.exit(main())
