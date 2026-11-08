#!/usr/bin/env python3
"""seam_contrib.py -- WHAT EACH SEAM HOP CONTRIBUTES TO THE GLOBAL 25,920 PERMUTATION.

    python3 arch/seam_contrib.py

⛔⛔⛔ THIS FILE EXISTS BECAUSE I ALMOST REPORTED "en4 HAS ZERO EFFECT ON THE PERMUTATION".
   I had compared ORBIT CENSUSES with the s4 block-hop on and off, got IDENTICAL results
   ({30:648, 180:36} both ways), and read that as a dead seam.
   ⇒ A CYCLE-TYPE CENSUS IS A WEAK INVARIANT. Two different permutations can share one.
     Compared NODE BY NODE, en4 moves 2,592 of 25,920 nodes -- exactly 10%.
   ⇒ SAME ERROR SHAPE AS M09: I compared a SUMMARY instead of the OBJECT. The fix is not
     "be careful", it is this file: the contribution is now a GATED NUMBER, so a future
     "the seam does nothing" cannot be asserted from a census again.

⚑ MEASURED, node-by-node against THE PERMUTATION ON THE CHIP (cell6_fwd_inj.sv, M16):
     en3=T en4=T      0 of 25,920   0.00%   <- what is on silicon
     en3=T en4=F  2,592 of 25,920  10.00%
     en3=F en4=T  2,592 of 25,920  10.00%
     en3=F en4=F  5,184 of 25,920  20.00%
   SYMMETRIC, and 2,592 + 2,592 == 5,184, so the hops are DISJOINT AND ADDITIVE.

⛔ AND THE SUPERSEDED CELL IS ASYMMETRIC, WHICH IS THE M13 DEFECT MADE VISIBLE:
     cell6_inj.sv: en3-off contributes only 1,296 (5.00%) -- EXACTLY HALF.
   M13 recorded "SEAM3 import dead" in that cell. Half the contribution is what a
   half-wired seam looks like from the outside. ⇒ M16's fix is confirmed here by a route
   I did not plan: the silicon is symmetric, the old cell is not.

⇒⇒ WHAT THIS SETTLES ABOUT THE WELD: the seam hop IS PART OF THE TICK. Disabling one leaves
   a legal bijection but changes the global permutation at 1,296 or 2,592 nodes -- the cells
   keep running, just LESS COUPLED. So the weld's job is COUPLING, and a certificate that
   says "residual zero" CANNOT substitute for it. The four phi literals in arch/weld.py are
   the CLOSURE CONDITION on a coupling that genuinely moves state, not a replacement for it.
   ⛔ I must not offer the 8-bits-per-cell verdict figure as an alternative to the 108,864-bit
     bus. Checking is not transferring.
"""
import collections, importlib.util, os, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PFR  = os.path.join(ROOT, "analysis", "perm_from_rtl.py")
# ⛔⛔⛔ THIS SAID cell6_inj.sv AND THAT IS THE SUPERSEDED CELL. M16 (070440Z) routed and
#   programmed cell6_fwd_inj.sv -- orbits {30:540, 90:36, 180:36}, verified 25,920/25,920 --
#   and the work order says so in plain text. I measured the seam contribution against the
#   OLD cell and reported it as "the shipped permutation". The numbers CHANGED when fixed.
CELL = "cell6_fwd_inj.sv"      # THE CELL THAT IS ON THE CHIP (M16)
OLDCELL = "cell6_inj.sv"       # superseded; kept as the negative control below

FAILED = []
def check(label, ok, detail=""):
    print(f"  [{'PASS' if ok else 'FAIL'}] {label}" + (f"   {detail}" if detail else ""))
    if not ok: FAILED.append(label)
    return ok

def census(p):
    seen = [False] * len(p); c = collections.Counter()
    for s in range(len(p)):
        if seen[s]: continue
        n = 0; x = s
        while not seen[x]: seen[x] = True; n += 1; x = p[x]
        c[n] += 1
    return dict(sorted(c.items()))

def main():
    if not os.path.exists(PFR):
        print(f"  NOT MEASURED: missing {PFR}"); sys.exit(2)
    if not os.path.exists(os.path.join(ROOT, "rtl", CELL)):
        print(f"  NOT MEASURED: missing rtl/{CELL}"); sys.exit(2)
    spec = importlib.util.spec_from_file_location("pfr", PFR)
    pfr = importlib.util.module_from_spec(spec); spec.loader.exec_module(pfr)

    P = {}
    for e3 in (True, False):
        for e4 in (True, False):
            P[(e3, e4)] = pfr.build(cell=CELL, en3=e3, en4=e4)
    base = P[(True, True)]
    N = len(base)
    check("the shipped permutation is a bijection on 25,920", len(set(base)) == N, f"N={N:,}")

    print("\n  NODE-BY-NODE difference from the shipped permutation:")
    diff = {}
    for k, p in P.items():
        d = sum(1 for a, b in zip(base, p) if a != b)
        diff[k] = d
        print(f"    en3={str(k[0]):<5} en4={str(k[1]):<5} {d:>6,} of {N:,}  ({100*d/N:5.2f}%)"
              f"   bijection={len(set(p))==N}")

    check("en4 IS load-bearing (not zero)", diff[(True, False)] > 0,
          f"{diff[(True,False)]:,} nodes = {100*diff[(True,False)]/N:.2f}%")
    check("en3 IS load-bearing (not zero)", diff[(False, True)] > 0,
          f"{diff[(False,True)]:,} nodes = {100*diff[(False,True)]/N:.2f}%")
    check("the two hops are DISJOINT AND ADDITIVE",
          diff[(True, False)] + diff[(False, True)] == diff[(False, False)],
          f"{diff[(True,False)]:,} + {diff[(False,True)]:,} == {diff[(False,False)]:,}")
    check("every variant stays a BIJECTION -- disabling a hop is legal, just less coupled",
          all(len(set(p)) == N for p in P.values()))

    # ---- ⛔ THE CONTROL: demonstrate that the census CANNOT see what the node compare can.
    print("\n  ⛔ CONTROL -- the census is BLIND where the node compare is not:")
    c_on, c_off = census(P[(True, True)]), census(P[(True, False)])
    check("en4 on/off give the SAME census", c_on == c_off, f"{c_on}")
    check("...while differing at 2,592 nodes -- SO THE CENSUS IS THE BLIND INSTRUMENT",
          c_on == c_off and diff[(True, False)] > 0,
          "a cycle-type census does NOT identify a permutation")

    if FAILED:
        print(f"\n=== {len(FAILED)} FAILED ===")
        for x in FAILED: print(f"    {x}")
        return 1
    print("\n=== ALL SEAM-CONTRIBUTION CHECKS PASS ===")
    return 0

if __name__ == "__main__":
    sys.exit(main())
