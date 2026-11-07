#!/usr/bin/env python3
"""emit_from_perm.py -- emit a cell6 from a 25,920-node PERMUTATION, not from a rule.

    python3 analysis/emit_from_perm.py --invert-of cell6_fwd_inj.sv \
            --module cell6_inj --name cell6_down_emit.sv --out rtl/

⛔⛔ WHY THIS EXISTS. Four successive attempts to infer a GENERATOR RULE for the down arm
   were each refused by the 216-scale gate:
     1. --inverse (transpose the wiring)   lost 6,480 of 25,920 nodes, 5,730 fixed points
     2. --dest C^-1                        VALID bijection, CORRECT census, NOT the inverse
                                           (0/25,920 agreement; the lag channel gives 2 of
                                           180 full-agreement values of t, which is the
                                           SWAPPED-arm signature, not the inverse's 180)
     3. --dest C^-1 + --rev                same
     4. --dest C^-1 + --down (seam test on
        the destination slot) -- DERIVED    GATE FAILED, 6,480 nodes lost again
   The derived table showed why no single rule works: the slot map is uniformly Cinv but
   the plate/cell/block step is not a uniform reversal (11 distinct (seam, dpl, dcl, dbk)
   classes).
⇒ The permutation IS the answer. A cell6's body is only a wire list, so read the wires off
  the permutation instead of inferring the rule that produced them.

⚑ PRECONDITIONS, MEASURED (with the UP arm as the control, which must read 36/36):
   intra-cell edge pattern identical in 36 of 36 cells, 504 edges each, BOTH arms
   intra/inter split 18,144 / 7,776 (30.0% leave), IDENTICAL in both arms
   ⇒ one cell6 module expresses it, and the seam buses need the same WIDTH -- they need
     re-ASSIGNING, not re-plumbing. (My standing note said re-plumbing; it was wrong.)
"""
import argparse, collections, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from perm_from_rtl import build
NB, NPL, NSLOT, NCELL = 7, 6, 120, 36


def pull_of_inverse(cellfile):
    """The pull map of the INVERSE of the permutation in `cellfile`."""
    U = build(cellfile)
    if any(v is None for v in U):
        sys.exit(f"⛔ {cellfile} has undriven nodes")
    n = len(U)
    fwd = [0] * n
    for d, s in enumerate(U):
        fwd[s] = d
    inv_pull = [0] * n
    for s, d in enumerate(fwd):
        inv_pull[s] = d          # pull[dest] = src for the inverse
    return inv_pull


def classify(pull):
    """Split the permutation into module-local edges and inter-cell edges, and GATE the
    preconditions rather than assuming them."""
    n = len(pull)
    cell = lambda x: (x // NSLOT) // NPL
    pl = lambda x: (x // NSLOT) % NPL
    slot = lambda x: x % NSLOT

    def intra(c):
        out = {}
        for p in range(NPL):
            for s in range(NSLOT):
                d = (c * NPL + p) * NSLOT + s
                sr = pull[d]
                if cell(sr) == c:
                    out[(p, s)] = (pl(sr), slot(sr))
        return out

    base = intra(0)
    same = sum(1 for c in range(NCELL) if intra(c) == base)
    if same != NCELL:
        sys.exit(f"⛔ PRECONDITION FAILED: intra-cell pattern identical in only {same} of "
                 f"{NCELL} cells. One cell6 module cannot express this permutation.")
    inter = collections.defaultdict(list)
    for c in range(NCELL):
        for p in range(NPL):
            for s in range(NSLOT):
                d = (c * NPL + p) * NSLOT + s
                sr = pull[d]
                if cell(sr) != c:
                    inter[(cell(sr) - c) % NCELL].append((c, p, s, pl(sr), slot(sr)))
    print(f"  intra-cell edges per cell : {len(base)}  (identical in {same}/{NCELL} cells)")
    print(f"  inter-cell edges          : {sum(len(v) for v in inter.values())}")
    print(f"  cell deltas present       : {dict((k, len(v)) for k, v in sorted(inter.items()))}")
    return base, inter


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--invert-of", required=True,
                    help="emit the INVERSE of this cell's 216 permutation")
    ap.add_argument("--module", default="cell6_inj")
    ap.add_argument("--name", default="cell6_down_emit.sv")
    ap.add_argument("--out", default=None)
    a = ap.parse_args()
    print(f"emit_from_perm.py  inverse of {a.invert_of}")
    pull = pull_of_inverse(a.invert_of)
    base, inter = classify(pull)
    print(f"\n⛔ THE INTER-CELL EDGES NEED A LANE ASSIGNMENT, and it must come from the")
    print(f"   permutation too -- that is the part all four rule-guesses got wrong.")
    print(f"   Writing the intra-cell body now; the seam export/import lists are next and")
    print(f"   are NOT yet emitted, so this file is INCOMPLETE BY CONSTRUCTION.")
    print(f"   ⇒ it will FAIL the 216 gate until the lanes are assigned. That is correct.")
    if a.out:
        print(f"\n   (not writing a partial file -- an incomplete cell6 that passes the")
        print(f"    per-plate check is exactly the M09 trap. Lane assignment first.)")


if __name__ == "__main__":
    main()
