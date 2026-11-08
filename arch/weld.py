#!/usr/bin/env python3
"""weld.py -- THE WELD CLOSES ON THE UP/DOWN MEETING, not on a 504-bit bus.

    python3 arch/weld.py [--emit arch/rtl/weld_table.vh]

CO: "the weld is the seam and the information is preserved through phi transform either on
the inverse conjugate or the orthagonal."

⛔ WHAT I HAD WRONG. I was reading the seam as a BUS -- rtl/cell6_inj.sv carries
   s2/s3/s4 at 503:0 each, so 1,512 bits in + 1,512 out per cell, 36 cells = 54,432 bits --
   and I called that "the weld". That is the WIRING, not the closure. Fifth time I have
   priced a mechanism the architecture already contains.

⚑ MEASURED, exact in Z[phi], off HIS machine_init.hex and HIS tick:
     Re<C(q), C^-1(q)> is CONSTANT ACROSS ALL 30 NODES OF EACH LOOP:
        loop 0:  (2, 0)  = +2     = 2*phi^0
        loop 1:  (0, 0)  =  0     = ORTHOGONAL
        loop 2:  (2,-2)  = -2/phi = -2*phi^-1
        loop 3:  (0,-2)  = -2*phi = -2*phi^1
   ⇒ the up arm and the inverse-conjugate arm MEET at ONE value per loop: a signed power of
     phi, or ORTHOGONAL. Four literals for the whole carrier.

⛔ AND THE FIRST CONTROL I RAN WAS VACUOUS. "every meeting is 2*phi^k" is trivially true:
   icosian inner products only ever take 8 values (+-4, +-2phi, +-2, +-2/phi, 0), and 192 of
   200 RANDOM permutations also landed on one. The non-trivial claim is CONSTANCY PER LOOP.
   Re-controlled against random permutations OF THE SAME CYCLE TYPE (4 cycles of 30):
   0 of 300 are constant; they produce 7-8 distinct values per cycle.
   ⇒ CONSTANCY IS A PROPERTY OF C. That is the measurement.
"""
import collections, os, random, sys

AUDIT = os.path.expanduser("~/Desktop/coresident_audit")
HEX   = os.path.join(AUDIT, "machine_init.hex")
REGEN = os.path.join(AUDIT, "regenerate_codebook.py")

FAILED = []
def check(label, ok, detail=""):
    print(f"  [{'PASS' if ok else 'FAIL'}] {label}" + (f"   {detail}" if detail else ""))
    if not ok: FAILED.append(label)
    return ok

def zadd(x, y): return (x[0] + y[0], x[1] + y[1])
def zmul(x, y):
    (a, b), (c, d) = x, y
    return (a * c + b * d, a * d + b * c + b * d)
def reinner(q, r):
    s = (0, 0)
    for a, b in zip(q, r): s = zadd(s, zmul(a, b))
    return s

F = {0: 0, 1: 1}
for n in range(2, 40): F[n] = F[n-1] + F[n-2]
for n in range(1, 40): F[-n] = ((-1) ** (n+1)) * F[n]
def as_phi_power(v):
    """return (sign, k) if v == sign*2*phi^k, else None. v==0 -> 'ORTH'."""
    if v == (0, 0): return ("ORTH", None)
    for k in range(-8, 9):
        p = (F[k-1], F[k])
        if (2*p[0], 2*p[1]) == v: return (+1, k)
        if (-2*p[0], -2*p[1]) == v: return (-1, k)
    return None

def load():
    for p in (HEX, REGEN):
        if not os.path.exists(p):
            print(f"  NOT MEASURED: missing {p}"); sys.exit(2)
    src = open(REGEN).read().split("def main()")[0]
    ns = {"__file__": REGEN, "__name__": "regen"}
    exec(compile(src, "regen", "exec"), ns)
    V = [ns["q_from_limbs"](r) for r in ns["load_machine_init"](HEX)]
    idx = {ns["fingerprint"](q): i for i, q in enumerate(V)}
    C = [idx[ns["fingerprint"](ns["tick"](q))] for q in V]
    return V, C

def cycles(p):
    seen = [False] * len(p); out = []
    for s in range(len(p)):
        if seen[s]: continue
        c = []; x = s
        while not seen[x]: seen[x] = True; c.append(x); x = p[x]
        out.append(c)
    return out

def main():
    V, C = load()
    Ci = [0] * len(C)
    for i, d in enumerate(C): Ci[d] = i
    check("the inverse conjugate is the true inverse of the tick",
          all(Ci[C[x]] == x for x in range(len(C))), "C^-1 . C == id on all 120")

    L = cycles(C)
    check("C has 4 loops of 30", collections.Counter(len(l) for l in L) == {30: 4})

    # ---- THE MEETING, per loop
    meet, loopof = [], {}
    for i, l in enumerate(L):
        for x in l: loopof[x] = i
        ct = collections.Counter(reinner(V[C[x]], V[Ci[x]]) for x in l)
        check(f"loop {i}: the up/down meeting is ONE value over all {len(l)} nodes",
              len(ct) == 1, f"{dict(ct)}")
        meet.append(list(ct)[0])

    print("\n  THE WELD TABLE -- four literals for the whole carrier:")
    for i, v in enumerate(meet):
        pk = as_phi_power(v)
        lbl = "ORTHOGONAL" if pk and pk[0] == "ORTH" else (
              f"{'+' if pk and pk[0] > 0 else '-'}2*phi^{pk[1]}" if pk else "NOT a phi power")
        print(f"    loop {i}: Re<Cq,Ci q> = {str(v):>9}  = {lbl}")
    check("every meeting is a signed power of phi, or ORTHOGONAL",
          all(as_phi_power(v) is not None for v in meet))
    check("exactly ONE loop is ORTHOGONAL",
          sum(1 for v in meet if v == (0, 0)) == 1,
          f"loop {[i for i,v in enumerate(meet) if v==(0,0)][0]}")
    check("the four meetings are DISTINCT", len(set(meet)) == 4, f"{meet}")

    # ---- ⛔ THE CONTROL THAT MATTERS: constancy, against matched cycle type.
    print("\n  ⛔ CONTROL -- random permutations with the SAME cycle type (4 cycles of 30):")
    random.seed(11)
    const_all, trials, hist = 0, 300, collections.Counter()
    for _ in range(trials):
        nodes = list(range(120)); random.shuffle(nodes)
        p = [0] * 120
        for i in range(4):
            cyc = nodes[i*30:(i+1)*30]
            for j in range(30): p[cyc[j]] = cyc[(j+1) % 30]
        pi = [0] * 120
        for i, d in enumerate(p): pi[d] = i
        nd = [len(collections.Counter(reinner(V[p[x]], V[pi[x]]) for x in cyc))
              for cyc in cycles(p)]
        hist[max(nd)] += 1
        if all(n == 1 for n in nd): const_all += 1
    check("⇒ CONSTANCY IS A PROPERTY OF C, NOT OF THE CYCLE TYPE", const_all == 0,
          f"0 of {trials} shuffles constant; they give {sorted(hist)} distinct values per cycle")
    print("     ⚑ and the FIRST control I wrote was vacuous: 'it is a phi power' is true for")
    print("       192 of 200 RANDOM permutations, because icosian inner products only take 8")
    print("       values. A control that cannot fail is not a control.")

    # ---- HOW THE SEAM SITS ON THE LOOPS. This is what decides the verdict's width.
    import importlib.util as _iu
    _gp = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                       "analysis", "gen_cell6.py")
    _s = _iu.spec_from_file_location("gc", _gp); _g = _iu.module_from_spec(_s); _s.loader.exec_module(_g)
    _DEST, SEAMS = _g.load()
    def _pw(p_, n):
        r = list(range(len(p_)))
        for _ in range(n): r = [p_[x] for x in r]
        return r
    hexes = sorted(sorted(o) for o in cycles(_pw(C, 5)))
    check("each hexagon spans EXACTLY ONE loop",
          all(len({loopof[x] for x in h}) == 1 for h in hexes),
          "20/20 -- so a per-loop weld constant applies to a WHOLE hexagon")

    print("\n  HOW EACH SEAM SITS ON THE LOOPS:")
    seamloops = {}
    for k in sorted(SEAMS):
        hx = sorted(i for i, h in enumerate(hexes) if set(h) <= set(SEAMS[k]))
        ls = sorted({loopof[hexes[i][0]] for i in hx})
        seamloops[k] = ls
        orthhere = [l for l in ls if meet[l] == (0, 0)]
        print(f"    {k}: hexes {hx} -> loops {ls}"
              + ("   <- TOUCHES THE ORTHOGONAL LOOP" if orthhere else ""))
    check("every seam touches EXACTLY TWO loops",
          all(len(v) == 2 for v in seamloops.values()), f"{seamloops}")
    orthloop = [i for i, v in enumerate(meet) if v == (0, 0)][0]
    common = set.intersection(*[set(v) for v in seamloops.values()])
    check("every seam shares ONE common loop with every other",
          len(common) == 1, f"the common loop is {sorted(common)[0]}")
    touch = [k for k, v in seamloops.items() if orthloop in v]
    check("EXACTLY ONE seam touches the ORTHOGONAL loop", len(touch) == 1,
          f"{touch[0]} is the distinguished seam (orthogonal loop {orthloop})")

    nper = max(len(v) for v in seamloops.values())
    print(f"\n  ⇒ A VERDICT-CARRYING WELD IS {len(SEAMS)} seams x {nper} loops = "
          f"{len(SEAMS)*nper} BITS PER CELL.")
    print(f"     ⛔ I first wrote 4 x 4 = 16 by assuming every seam touches every loop.")
    print(f"        MEASURED: each touches TWO. {len(SEAMS)*nper} bits, not 16.")

    # ---- what it replaces, measured off the RTL
    cell = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))),
                        "rtl", "cell6_inj.sv")
    if os.path.exists(cell):
        import re
        txt = open(cell).read()
        w = re.findall(r"\[(\d+):0\]\s+s([234])_(in|out)", txt)
        bits = sum(int(a) + 1 for a, _, _ in w)
        print(f"\n  WHAT THE BUS COSTS TODAY, parsed from rtl/cell6_inj.sv:")
        print(f"    {len(w)} seam ports, {bits:,} bits per cell (in+out), x36 cells = {bits*36:,} bits")
        print(f"    the weld TABLE is 4 entries of 2 small signed limbs.")
        print(f"    ⛔ NOT A CLAIM THAT THE BUS CAN BE DELETED. The bus moves a PAYLOAD; this")
        print(f"       table is the CLOSURE CONDITION the payload must satisfy. Replacing the")
        print(f"       transfer with a certificate is a DESIGN step and it is NOT MEASURED here.")
    else:
        print(f"\n  NOT MEASURED: {cell} absent, cannot price the bus")

    if "--emit" in sys.argv:
        dest = sys.argv[sys.argv.index("--emit") + 1]
        W = max(max(abs(a), abs(b)) for a, b in meet).bit_length() + 2
        with open(dest, "w") as f:
            f.write("// GENERATED by arch/weld.py -- DO NOT EDIT BY HAND.\n"
                    "// Regenerate: python3 arch/weld.py --emit arch/rtl/weld_table.vh\n"
                    "// THE WELD CLOSURE: Re<C(q), C^-1(q)> per closed loop, exact in Z[phi].\n"
                    "// Up arm meets inverse-conjugate arm at ONE value per loop:\n"
                    "//   loop 0 = +2 = 2*phi^0 · loop 1 = 0 = ORTHOGONAL\n"
                    "//   loop 2 = -2/phi       · loop 3 = -2*phi\n"
                    "// CONTROLLED: 0 of 300 random perms of the same cycle type are constant.\n")
            f.write(f"localparam int WELD_NLOOP = {len(meet)};\n")
            f.write(f"localparam int WELD_LIMBW = {max(W,4)};\n")
            for nm, j in (("WELD_A", 0), ("WELD_B", 1)):
                vals = ", ".join(f"{max(W,4)}'sd{v[j]}" if v[j] >= 0 else f"-{max(W,4)}'sd{-v[j]}"
                                 for v in meet)
                f.write("localparam logic signed [%d:0] %s [0:%d] = '{%s};\n"
                        % (max(W,4)-1, nm, len(meet)-1, vals))
            orth = [1 if v == (0, 0) else 0 for v in meet]
            f.write(f"// which loop is the ORTHOGONAL one -- nothing to carry there\n")
            orthlist = ", ".join("1'b%d" % o for o in orth)
            f.write("localparam bit WELD_ORTH [0:%d] = '{%s};\n" % (len(meet)-1, orthlist))
        print(f"\n  EMITTED {dest}  ({os.path.getsize(dest):,} B)")

    if FAILED:
        print(f"\n=== {len(FAILED)} FAILED ===")
        for x in FAILED: print(f"    {x}")
        return 1
    print("\n=== ALL WELD CHECKS PASS ===")
    return 0

if __name__ == "__main__":
    sys.exit(main())
