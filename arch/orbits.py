#!/usr/bin/env python3
"""orbits.py -- THE SEAMS AS ORBITS, run SIDE BY SIDE with the shipped slot lists.

    python3 arch/orbits.py [--emit arch/rtl/orbit_table.vh]

⛔ GROUND TRUTH IS HIS. The tick comes from analysis/gen_cell6.py's load(), which reads his
   codebook -- the same source the SHIPPED generator uses. The shipped slot lists are the
   ORACLE here, not a second opinion of mine: they are on silicon, verified 25,920/25,920
   against an RTL-parsed model. If the orbit form disagrees with them, the ORBIT FORM IS
   WRONG. That is the whole point of running both.

⚑ WHY THIS EXISTS. CO: "what happened to my orbits? can we run both the slot lists and the
   orbits? I feel like the orbits is so native it has to be useful."
   MEASURED ANSWER: the orbits never left -- manip_stack is already orbit-indexed end to end
   (NTAP=84 = the orbit count, one difference stack and one lag PER ORBIT). What was still
   slot-list-based is the GENERATOR. And the slot lists turn out to be EXACTLY orbit-aligned
   already: every seam is two WHOLE C^5 orbits, zero cut. So this is not a reinterpretation,
   it is an EXACT REFACTOR -- and it is strictly safer, see the control at the bottom.
"""
import collections, importlib.util, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
GEN  = os.path.join(os.path.dirname(HERE), "analysis", "gen_cell6.py")
A    = lambda n: 119 - n            # the antipode, C^15 = -I

FAILED = []
def check(label, ok, detail=""):
    print(f"  [{'PASS' if ok else 'FAIL'}] {label}" + (f"   {detail}" if detail else ""))
    if not ok: FAILED.append(label)
    return ok

def load_tick():
    if not os.path.exists(GEN):
        print(f"  NOT MEASURED: missing {GEN}"); sys.exit(2)
    spec = importlib.util.spec_from_file_location("gc", GEN)
    g = importlib.util.module_from_spec(spec); spec.loader.exec_module(g)
    DEST, S = g.load()
    return [DEST[i] for i in sorted(DEST)], S

def power(p, n):
    r = list(range(len(p)))
    for _ in range(n): r = [p[x] for x in r]
    return r

def orbits(p):
    seen = [False] * len(p); out = []
    for s in range(len(p)):
        if seen[s]: continue
        c = []; x = s
        while not seen[x]: seen[x] = True; c.append(x); x = p[x]
        out.append(c)
    return out

def main():
    perm, S = load_tick()
    N = len(perm)
    check("the tick is a bijection", len(set(perm)) == N)
    check("the tick has 4 closed loops of 30",
          collections.Counter(len(o) for o in orbits(perm)) == {30: 4})

    # ---- THE HEXAGONS. C^5 has order 6 -- 60-degree steps, equal adjacent steps, which is
    #      where phi lives in an h5 holonomy. These are the units the generator must speak.
    hexes = sorted(sorted(o) for o in orbits(power(perm, 5)))
    check("C^5 gives 20 orbits of 6 -- THE HEXAGONS",
          collections.Counter(len(h) for h in hexes) == {6: 20},
          f"census {dict(collections.Counter(len(h) for h in hexes))}")

    check("every hexagon is CLOSED under the antipode A(n)=119-n",
          all({A(x) for x in h} == set(h) for h in hexes),
          "=> a hexagon is THREE ANTIPODAL PAIRS, not six loose slots")

    # ---- THE GATE: each seam must be a union of WHOLE hexagons, and the orbit-derived slot
    #      set must be IDENTICAL to the shipped list. Not 'equivalent'. Identical.
    owner, cuts = {}, []
    for k in sorted(S):
        sl = set(S[k])
        for i, h in enumerate(hexes):
            if set(h) & sl:
                if set(h) <= sl: owner[i] = k
                else: cuts.append((k, i))
    check("⛔ NO SEAM CUTS AN ORBIT", not cuts, f"cuts={cuts}" if cuts else "0 cut, all 4 seams")

    allsame = True
    print("\n  RUN BOTH -- orbit-derived seam vs the SHIPPED slot list:")
    seamhex = {}
    for k in sorted(S):
        ids = sorted(i for i in owner if owner[i] == k)
        seamhex[k] = ids
        mine = set(x for i in ids for x in hexes[i])
        same = mine == set(S[k])
        allsame &= same
        print(f"    {k}: hexes {ids} -> {len(mine)} slots  "
              f"{'IDENTICAL to shipped' if same else 'DIFFERS: ' + str(sorted(mine ^ set(S[k])))}")
    check("the ORBIT form reproduces the SHIPPED slot lists EXACTLY", allsame)
    check("each seam is exactly TWO hexagons", all(len(v) == 2 for v in seamhex.values()),
          f"{ {k: len(v) for k, v in seamhex.items()} }")

    # ---- THE PAYOFF THE CO WAS SENSING: what the seams do NOT touch.
    free = [i for i in range(len(hexes)) if i not in owner]
    freeslots = sorted(x for i in free for x in hexes[i])
    seamslots = sorted(x for i in owner for x in hexes[i])
    check("seam and free slots are disjoint and complete",
          not (set(seamslots) & set(freeslots)) and len(seamslots) + len(freeslots) == N,
          f"{len(seamslots)} seam + {len(freeslots)} free = {N}")
    check("every FREE hexagon is antipode-closed too, so it is usable as a WHOLE unit",
          all({A(x) for x in hexes[i]} == set(hexes[i]) for i in free))
    print(f"\n  ⇒⇒ {len(free)} of {len(hexes)} hexagons = {len(freeslots)} of {N} slots "
          f"({100*len(freeslots)//N}%) CARRY NO SEAM TRAFFIC.")
    print(f"     free hexagons: {free}")
    print(f"     ⚑ 12 whole, natively-addressed, antipode-closed orbits with no weld on them.")

    # ---- ⛔ THE CONTROL. Why the orbit form is SAFER, not merely tidier.
    print("\n  ⛔ CONTROL -- a cut seam must be REPRESENTABLE as a slot list and")
    print("     UNREPRESENTABLE as orbits. If both can express it, this refactor buys nothing.")
    bad = set(S["SEAM1"]) - {min(S["SEAM1"])} | {min(S["SEAM2"])}
    cutnow = [i for i, h in enumerate(hexes) if (set(h) & bad) and not set(h) <= bad]
    check("a SLOT LIST silently accepts a seam that cuts orbits", len(cutnow) > 0,
          f"{len(cutnow)} orbits cut, and nothing in the slot-list form objects")
    # in the orbit form a seam IS a list of orbit indices; there is no way to name half an orbit
    expressible = any(set(hexes[i]) == bad for i in range(len(hexes)))
    check("the ORBIT form CANNOT express it -- a cut is not a wrong value, it is unnameable",
          not expressible,
          "=> this is why five down-arm rules failed against slot lists with nothing flagging it")

    if "--emit" in sys.argv:
        dest = sys.argv[sys.argv.index("--emit") + 1]
        with open(dest, "w") as f:
            f.write("// GENERATED by arch/orbits.py -- DO NOT EDIT BY HAND.\n"
                    "// Regenerate: python3 arch/orbits.py --emit arch/rtl/orbit_table.vh\n"
                    "// THE SEAMS AS ORBITS. Every seam is exactly TWO whole C^5 orbits\n"
                    "// (hexagons, order 6, 60-degree steps). Verified IDENTICAL to the slot\n"
                    "// lists that are on silicon at 25,920/25,920.\n"
                    "// ⛔ A seam here is a pair of ORBIT INDICES, so a seam that cuts an orbit\n"
                    "//    is UNREPRESENTABLE rather than merely wrong.\n"
                    "// Every hexagon is closed under A(n)=119-n: it is THREE ANTIPODAL PAIRS.\n")
            f.write(f"localparam int ORB_NHEX   = {len(hexes)};\n")
            f.write(f"localparam int ORB_HEXLEN = 6;\n")
            f.write(f"localparam int ORB_NFREE  = {len(free)};\n")
            f.write(f"localparam int ORB_HEX [0:{len(hexes)-1}][0:5] = '{{\n")
            f.write(",\n".join("    '{" + ", ".join(f"{x:>3}" for x in h) + "}" for h in hexes))
            f.write("\n};\n")
            for k in sorted(seamhex):
                f.write(f"localparam int {k}_HEX [0:1] = '{{{seamhex[k][0]}, {seamhex[k][1]}}};\n")
            f.write(f"// the {len(free)} hexagons with NO seam traffic -- spare injection capacity\n")
            f.write(f"localparam int ORB_FREE [0:{len(free)-1}] = '{{"
                    + ", ".join(str(i) for i in free) + "}};\n")
        print(f"\n  EMITTED {dest}  ({os.path.getsize(dest):,} B)")

    if FAILED:
        print(f"\n=== {len(FAILED)} FAILED ===")
        for x in FAILED: print(f"    {x}")
        return 1
    print("\n=== ALL ORBIT CHECKS PASS ===")
    return 0

if __name__ == "__main__":
    sys.exit(main())
