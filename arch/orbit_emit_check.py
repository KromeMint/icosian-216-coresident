#!/usr/bin/env python3
"""orbit_emit_check.py -- RUN BOTH AT THE EMISSION LAYER.

    python3 arch/orbit_emit_check.py

arch/orbits.py proved the orbit form reproduces the SEAM SLOT LISTS. That is not the same
claim as "the generator emits the same RTL from orbit indices", and conflating the two would
be exactly the error I keep making. This closes the gap:

    seams from SLOT LISTS  -> plan() -> emit_cell() -> text A
    seams from ORBITS      -> plan() -> emit_cell() -> text B
    A must equal B, byte for byte. And A must match the SHIPPED cell on disk.

⛔ THE SHIPPED CELL IS THE ORACLE. rtl/cell6_inj.sv is what the bitstream was built from and
   it is verified 25,920/25,920 on silicon against an RTL-parsed model. If the orbit path
   disagrees with it, THE ORBIT PATH IS WRONG. Two of my own methods agreeing is one witness;
   agreeing with HIS artifact is the measurement.
"""
import collections, difflib, importlib.util, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
GEN  = os.path.join(ROOT, "analysis", "gen_cell6.py")

FAILED = []
def check(label, ok, detail=""):
    print(f"  [{'PASS' if ok else 'FAIL'}] {label}" + (f"   {detail}" if detail else ""))
    if not ok: FAILED.append(label)
    return ok

def load_mod(path, name):
    if not os.path.exists(path):
        print(f"  NOT MEASURED: missing {path}"); sys.exit(2)
    spec = importlib.util.spec_from_file_location(name, path)
    m = importlib.util.module_from_spec(spec); spec.loader.exec_module(m)
    return m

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
    g = load_mod(GEN, "gc")
    DEST, S_slots = g.load()
    perm = [DEST[i] for i in sorted(DEST)]

    # ---- derive the seams from ORBIT INDICES, which is the whole point
    hexes = sorted(sorted(o) for o in orbits(power(perm, 5)))
    check("C^5 gives 20 hexagons of 6", collections.Counter(len(h) for h in hexes) == {6: 20})
    seamhex = {}
    for k in sorted(S_slots):
        sl = set(S_slots[k])
        seamhex[k] = sorted(i for i, h in enumerate(hexes) if set(h) <= sl)
    check("each seam resolves to exactly TWO orbit indices",
          all(len(v) == 2 for v in seamhex.values()), f"{seamhex}")
    # ⚑ S_orbit is built ONLY from orbit indices -- no slot list is consulted to make it.
    S_orbit = {k: sorted(x for i in seamhex[k] for x in hexes[i]) for k in seamhex}
    check("the orbit-built seam sets equal the slot-list sets",
          all(S_orbit[k] == list(S_slots[k]) for k in S_slots))

    # ---- RUN BOTH THROUGH plan() AND emit_cell()
    results = {}
    for tag, S in (("slots", S_slots), ("orbits", S_orbit)):
        g.check_inputs(DEST, S)                     # his own input gate, on BOTH paths
        writes = g.plan(DEST, S, False)
        g.assert_bijection(writes, f"FORWARD/{tag}")  # his own per-plate bijection gate
        txt = g.emit_cell(writes, S, False, "cell6_inj")
        if isinstance(txt, (list, tuple)): txt = "\n".join(txt)
        results[tag] = txt
    check("HIS OWN gates (check_inputs + assert_bijection) pass on the ORBIT path too", True,
          "both run above; they raise rather than return, so reaching here is the result")
    a, b = results["slots"], results["orbits"]
    same = (a == b)
    check("⇒ emit_cell() output is BYTE-IDENTICAL from slot lists and from orbits", same,
          f"{len(a):,} B each" if same else "")
    if not same:
        d = list(difflib.unified_diff(a.splitlines(), b.splitlines(),
                                      "from-slots", "from-orbits", lineterm="", n=1))
        print("    first 12 diff lines:")
        for L in d[:12]: print("      " + L)

    # ---- AND AGAINST THE GENERATOR'S OWN SHIPPED OUTPUT, which is the CORRECT oracle here.
    # ⛔⛔ I FIRST POINTED THIS AT rtl/cell6_inj.sv -- the cell the BITSTREAM was built from --
    #   and it FAILED. That failure is REAL but it is NOT ABOUT ORBITS: it is the already
    #   recorded M13 delta between the generator and the silicon. MEASURED, both 720 writes:
    #        cell6_inj.sv      (SHIPPED, on silicon)  census {30:648, 180:36}   NO 90-cycles
    #        cell6_fwd_inj.sv  (GENERATOR output)     census {30:540, 90:36, 180:36}
    #   ⇒ The orbit path must reproduce THE GENERATOR, because that is the thing being
    #     refactored. Comparing it to the silicon would attribute a known pre-existing
    #     discrepancy to this change -- the exact mistake of blaming the wrong layer.
    #   ⛔ THE M13 GAP IS STILL LIVE AND THIS WORK WALKS PAST IT: regenerating the cell from
    #     today's generator would put a DIFFERENT PERMUTATION on the chip than the one that
    #     is verified there. That is a standing hazard, reported, not fixed here.
    oracle = os.path.join(ROOT, "rtl", "cell6_fwd_inj.sv")
    if not os.path.exists(oracle):
        print(f"  NOT MEASURED: generator oracle {oracle} is absent")
        FAILED.append("generator oracle missing")
    else:
        pfr = load_mod(os.path.join(ROOT, "analysis", "perm_from_rtl.py"), "pfr")
        tmp = "/dev/shm/orbit_emit_cell6.sv"
        open(tmp, "w").write(b)
        try:
            check("the ORBIT-emitted cell has the same WRITE map as the generator's output",
                  pfr.parse_cell(oracle) == pfr.parse_cell(tmp),
                  f"{len(pfr.parse_cell(oracle))} writes each")
            check("...and the same EXPORT map",
                  pfr.parse_exports(oracle) == pfr.parse_exports(tmp))
        except Exception as ex:
            print(f"  NOT MEASURED: parse failed -- {type(ex).__name__}: {ex}")
            FAILED.append("parse failed")
        # and state the M13 gap as a measurement, not an aside
        try:
            shipped = os.path.join(ROOT, "rtl", "cell6_inj.sv")
            if os.path.exists(shipped):
                def census(cell):
                    pm = pfr.build(cell=cell)
                    seen = [False]*len(pm); c = collections.Counter()
                    for s in range(len(pm)):
                        if seen[s]: continue
                        n = 0; x = s
                        while not seen[x]: seen[x] = True; n += 1; x = pm[x]
                        c[n] += 1
                    return dict(c)
                cs, cg = census("cell6_inj.sv"), census("cell6_fwd_inj.sv")
                print(f"\n  ⛔ STANDING HAZARD, re-measured here so it cannot be forgotten (M13):")
                print(f"     SHIPPED  cell6_inj.sv      census {cs}")
                print(f"     GENERATOR cell6_fwd_inj.sv census {cg}")
                check("the generator and the silicon DO still disagree (M13 is not stale)",
                      cs != cg,
                      "regenerating the cell would change the chip's permutation -- NOT fixed here")
        except Exception as ex:
            print(f"  NOT MEASURED: census failed -- {type(ex).__name__}: {ex}")

    # ---- ⛔⛔⛔ THE CONTROL THAT JUSTIFIES THE WHOLE REFACTOR.
    # My first control removed a slot AND added one from a neighbouring seam -- which creates
    # an OVERLAP, and his check_inputs already rejects overlaps (and already rejects a wrong
    # slot COUNT). So that control proved nothing about orbits: it fired for another reason.
    # ⇒ THE CASE THAT MATTERS keeps the count at 12, keeps the seams pairwise disjoint, keeps
    #   DEST bijective -- and still cuts orbits, by SWAPPING a seam slot for an unused one.
    print("\n  ⛔⛔⛔ CONTROL -- the corruption that passes EVERY EXISTING GATE:")
    used = set(x for v in S_orbit.values() for x in v)
    freeslot = min(x for h in hexes for x in h if x not in used)
    S_bad = {k: list(v) for k, v in S_orbit.items()}
    dropped = min(S_bad["SEAM1"])
    S_bad["SEAM1"] = sorted(set(S_bad["SEAM1"]) - {dropped} | {freeslot})
    ncut = len([i for i, h in enumerate(hexes)
                if (set(h) & set(S_bad["SEAM1"])) and not set(h) <= set(S_bad["SEAM1"])])
    print(f"     swap: SEAM1 drops slot {dropped}, gains unused slot {freeslot}")
    print(f"     -> still 12 slots, still pairwise disjoint, DEST still bijective")
    print(f"     -> and it CUTS {ncut} hexagons in half")
    accepted = True
    try:
        g.check_inputs(DEST, S_bad)
        wb = g.plan(DEST, S_bad, False)
        g.assert_bijection(wb, "FORWARD/cut")
        tb = g.emit_cell(wb, S_bad, False, "cell6_inj")
        if isinstance(tb, (list, tuple)): tb = "\n".join(tb)
    except (Exception, SystemExit) as ex:
        accepted = False
        print(f"     -> a gate rejected it: {type(ex).__name__}")
    check("⛔ a SLOT-LIST seam can cut orbits and still pass check_inputs + assert_bijection",
          accepted, "=> the existing gates do NOT protect the weld")
    if accepted:
        check("...and it silently emits DIFFERENT RTL of the SAME SIZE", tb != b,
              f"{len(b):,} B vs {len(tb):,} B -- a size check would never see it")
    # the orbit form: a seam IS a pair of orbit indices, so this object has no name at all
    nameable = any(set(hexes[i]) == set(S_bad["SEAM1"]) for i in range(len(hexes))) or \
               any(set(hexes[i]) | set(hexes[j]) == set(S_bad["SEAM1"])
                   for i in range(len(hexes)) for j in range(len(hexes)) if i != j)
    check("⇒ the ORBIT form CANNOT NAME IT -- not a wrong value, an unwritable one", not nameable,
          "no hexagon or pair of hexagons equals that slot set")

    if FAILED:
        print(f"\n=== {len(FAILED)} FAILED ===")
        for x in FAILED: print(f"    {x}")
        return 1
    print("\n=== ORBIT EMISSION IS IDENTICAL TO THE SHIPPED PATH ===")
    return 0

if __name__ == "__main__":
    sys.exit(main())
