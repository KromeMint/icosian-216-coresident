#!/usr/bin/env python3
"""field2.py -- FIELD 2's content (the tick's step angle) and THE DIFFERENCE STACK'S IDENTITY,
both re-derived from the CO's own artifacts. Emits arch/rtl/field2_table.vh.

    python3 arch/field2.py [--emit arch/rtl/field2_table.vh]

⛔ GROUND TRUTH IS HIS: ~/Desktop/coresident_audit/{machine_init.hex,regenerate_codebook.py}.
   Absent => NOT MEASURED and exit 2. No fallback to a model of mine (the M09 defect).

⛔⛔⛔ TWO THINGS IN HERE CONTRADICT WHAT I WAS CARRYING. Both are reported loud because a
   result that contradicts me is the most valuable output of the watch.

   1. I carried "FIELD 2 = four per-loop step angles (144/120/108/90)".
      MEASURED on HIS tick over HIS codebook: 72 / 120 / 144 / 180 (folded).
      120 and 144 reproduce. ⛔ 90 and 108 DO NOT -- and they are absent from ALL 7,140
      pairwise relations on the 120-vertex carrier, whose entire angle spectrum is
      {72,120,144,180,216,240,288,360}. (The 360 x60 is the 60 antipodal pairs -- the
      SU(2) double-cover signature.)
      ⚠ 144/120/108/90 IS the interior-angle run of decagon/hexagon/pentagon/square, so it
      is plausibly a real fact about a DIFFERENT object (shell/plate geometry). I am not
      overwriting his record -- I am recording that it is NOT the step angle of C.

   2. I shipped `lin = ((r1-r0)==r2) && ((r2-r1)==r3)` as "the lineage identity".
      MEASURED: it rejects 12 of 12 ticks of a proven-correct cubic stack, and it rejects
      every non-zero CONSTANT -- which is exactly what field 2 carries.
      ⇒ THERE IS NO CONSTRAINT AMONG THE FOUR LANES AT ONE INSTANT. Any four numbers are a
        valid cubic. The identity is TEMPORAL: next(x_k) = x_k + x_{k+1}.
      ⇒ ROOT CAUSE is the same one as the lag bug: one cert rule for pairs of different
        KINDS, and a rule I never tested against a known-good stack.
"""
import os, sys, collections, math

AUDIT = os.path.expanduser("~/Desktop/coresident_audit")
HEX   = os.path.join(AUDIT, "machine_init.hex")
REGEN = os.path.join(AUDIT, "regenerate_codebook.py")
PHI   = (1 + 5 ** 0.5) / 2

FAILED = []
def check(label, ok, detail=""):
    print(f"  [{'PASS' if ok else 'FAIL'}] {label}" + (f"   {detail}" if detail else ""))
    if not ok: FAILED.append(label)
    return ok

def zadd(x, y): return (x[0] + y[0], x[1] + y[1])
def zmul(x, y):
    (a, b), (c, d) = x, y
    return (a * c + b * d, a * d + b * c + b * d)

def load():
    for p in (HEX, REGEN):
        if not os.path.exists(p):
            print(f"  NOT MEASURED: missing {p}"); sys.exit(2)
    src = open(REGEN).read().split("def main()")[0]
    ns = {"__file__": REGEN, "__name__": "regen"}
    exec(compile(src, "regen", "exec"), ns)
    verts = [ns["q_from_limbs"](r) for r in ns["load_machine_init"](HEX)]
    idx = {ns["fingerprint"](q): i for i, q in enumerate(verts)}
    perm = [idx[ns["fingerprint"](ns["tick"](q))] for q in verts]
    return ns, verts, perm

def cycles(perm):
    seen = [False] * len(perm); out = []
    for s in range(len(perm)):
        if seen[s]: continue
        c = []; x = s
        while not seen[x]: seen[x] = True; c.append(x); x = perm[x]
        out.append(c)
    return out

def main():
    ns, verts, perm = load()
    check("the tick is a bijection on the 120", len(set(perm)) == len(verts))
    loops = cycles(perm)
    check("C has 4 closed loops of 30", collections.Counter(len(l) for l in loops) == {30: 4},
          f"census {dict(collections.Counter(len(l) for l in loops))}")

    # ---- FIELD 2: Re<q, C(q)>, EXACT in Z[phi]. No floats, no trig.
    def reinner(q, r):
        s = (0, 0)
        for cq, cr in zip(q, r): s = zadd(s, zmul(cq, cr))
        return s

    lits, const_ok = [], True
    print("\n  FIELD 2 -- Re<q,C(q)> per closed loop, EXACT:")
    for li, l in enumerate(loops):
        c = collections.Counter(reinner(verts[k], verts[perm[k]]) for k in l)
        if len(c) != 1: const_ok = False
        v = list(c)[0]; lits.append(v)
        f = (v[0] + v[1] * PHI) / 4.0
        th = math.degrees(2 * math.acos(abs(max(-1.0, min(1.0, f)))))
        print(f"    loop {li} (len {len(l):>3}): {str(v):>9} = {v[0]:+d}{v[1]:+d}phi"
              f"  -> cos(theta/2) = {f:+.6f}  -> theta = {th:>8.4f} deg")
    check("the step is a SINGLE EXACT Z[phi] value per loop ('constant per loop')", const_ok)
    check("the four loops carry four DISTINCT literals", len(set(lits)) == 4, f"{lits}")

    # ---- the contradiction, measured exhaustively
    spec = set()
    V = [[c[0] + c[1] * PHI for c in q] for q in verts]
    for i in range(len(V)):
        for j in range(i + 1, len(V)):
            c = max(-1.0, min(1.0, sum(a * b for a, b in zip(V[i], V[j])) / 4.0))
            spec.add(round(math.degrees(2 * math.acos(c)), 4))
    check("⛔ 90 and 108 deg are ABSENT from all pairwise relations on the carrier",
          90.0 not in spec and 108.0 not in spec, f"spectrum = {sorted(spec)}")
    check("...while 120 and 144 ARE present", 120.0 in spec and 144.0 in spec)

    # ---- THE DIFFERENCE STACK'S IDENTITY, and the refutation of `lin`
    def advance(st): return [st[0] + st[1], st[1] + st[2], st[2] + st[3], st[3]]
    st, out = [0, 1, 6, 6], []
    for _ in range(24): out.append(st[0]); st = advance(st)
    check("W=n^3, 24 terms, regenerated from FOUR numbers (0,1,6,6) by next(x_k)=x_k+x_{k+1}",
          out == [n ** 3 for n in range(24)])
    st, bad = [0, 1, 6, 7], []
    for _ in range(24): bad.append(st[0]); st = advance(st)
    d = next((i for i, (a, b) in enumerate(zip(bad, out)) if a != b), None)
    check("CONTROL: perturbing d3 diverges", d is not None, f"first difference at term {d}")

    lin = lambda s: ((s[1] - s[0]) == s[2]) and ((s[2] - s[1]) == s[3])
    dip = lambda s: (s[1] == -s[0]) and (s[0] != 0)
    st, rej = [0, 1, 6, 6], 0
    for _ in range(12):
        if not (lin(st) or dip(st)): rej += 1
        st = advance(st)
    check("⛔ THE SHIPPED `lin` REJECTS A PROVEN-CORRECT CUBIC STACK", rej == 12,
          f"{rej} of 12 ticks rejected => lin is not the lineage identity")
    check("⛔ ...and it rejects every NON-ZERO CONSTANT, which is what field 2 carries",
          all(not (lin([k, 0, 0, 0]) or dip([k, 0, 0, 0])) for k in (1, -2, 5)))
    check("the CORRECT rule accepts a constant: a constant is a FIXED POINT of the advance",
          all(advance([k, 0, 0, 0]) == [k, 0, 0, 0] for k in (0, 1, -2, 5, -7)))

    if "--emit" in sys.argv:
        dest = sys.argv[sys.argv.index("--emit") + 1]
        W = max(max(abs(a), abs(b)) for a, b in lits).bit_length() + 1
        with open(dest, "w") as f:
            f.write("// GENERATED by arch/field2.py -- DO NOT EDIT BY HAND.\n"
                    "// Regenerate: python3 arch/field2.py --emit arch/rtl/field2_table.vh\n"
                    "// FIELD 2's content: Re<q,C(q)> per closed loop of the tick, EXACT in\n"
                    "// Z[phi] as (a,b) = a + b*phi. MEASURED off HIS machine_init.hex.\n"
                    "// Step angles 72/120/144/180 deg. ⛔ NOT 144/120/108/90 -- 90 and 108 are\n"
                    "// absent from all 7,140 pairwise relations on the carrier.\n"
                    "// ⚑ These are LITERALS IN THE SOURCE: no trig, no table lookup, no DSP.\n")
            f.write(f"localparam int F2_NLOOP = {len(lits)};\n")
            f.write(f"localparam int F2_LIMBW = {max(W, 4)};\n")
            for nm, k in (("F2_A", 0), ("F2_B", 1)):
                vals = ", ".join(f"{max(W,4)}'sd{v[k]}" if v[k] >= 0 else f"-{max(W,4)}'sd{-v[k]}"
                                 for v in lits)
                f.write(f"localparam logic signed [{max(W,4)-1}:0] {nm} [0:{len(lits)-1}] = "
                        f"'{{{vals}}};\n")
        print(f"\n  EMITTED {dest}  ({os.path.getsize(dest):,} B)")

    print(f"\n  ⇒⇒ FIELD 2'S CONTENT IS FOUR Z[phi] LITERALS: {lits}")
    print("     Two small signed limbs each. A constant is a FIXED POINT of the difference")
    print("     advance, so field 2 needs an ORDER-0 cert arm -- which `lin` denied it.")

    if FAILED:
        print(f"\n=== {len(FAILED)} FAILED ===")
        for f in FAILED: print(f"    {f}")
        return 1
    print("\n=== ALL FIELD 2 CHECKS PASS ===")
    return 0

if __name__ == "__main__":
    sys.exit(main())
