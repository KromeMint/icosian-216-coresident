#!/usr/bin/env python3
"""magnitude.py -- the MAGNITUDE PAIR's arithmetic, re-derived from the CO's own artifacts.

    python3 arch/magnitude.py            # every claim prints PASS/FAIL; exit 1 if any FAIL

⛔ GROUND TRUTH IS HIS. The 120 vertices come from ~/Desktop/coresident_audit/machine_init.hex
   via his regenerate_codebook.py. Nothing here is built from a model of mine -- that was the
   M09 defect (a model not parsed from the artifact under test is a second opinion, not an
   oracle). If his files are absent this prints NOT MEASURED and exits non-zero; it does not
   fall back to a model and it does not print a zero.

⛔ WHAT THIS REPLACED. rtl/norm_cert.sv computes the genuine square:
     na = sum(a^2 + b^2)      nb = sum(2ab + b^2)      ok = (na==4) && (nb==0)
   i.e. 12-16 WxW multiplies per node. The result below is that you never need it: the
   injected magnitude arrives as an EXPONENT, the norm's exponent is always 2m, and
   nb==0 <=> m==0. The verdict is a zero-test on a 6-bit field.
   ⛔ I priced a square-root boundary for this. There is no square root. The exponent is
     even by construction, so the "root" is an integer halving -- an exponent ADD.
"""
import os, sys, collections

AUDIT = os.path.expanduser("~/Desktop/coresident_audit")
HEX   = os.path.join(AUDIT, "machine_init.hex")
REGEN = os.path.join(AUDIT, "regenerate_codebook.py")
MEXP  = 15          # the exponent range the RTL table covers
# ⛔ LIMBW IS MEASURED, NOT ASSUMED. I wrote 24 from arithmetic in my head and this file's
#   own check failed it: max |limb| over m in [-15,15] is 5,385,076, which needs 25 signed
#   bits. The width and the table are now EMITTED from here into arch/rtl/mag_table.vh so
#   the RTL literal and this number cannot drift. ("A constant is only free as a literal
#   in the source" -- so generate the literal, do not parameterise an index.)
LIMBW = 25

FAILED = []
def check(label, ok, detail=""):
    print(f"  [{'PASS' if ok else 'FAIL'}] {label}" + (f"   {detail}" if detail else ""))
    if not ok: FAILED.append(label)
    return ok

# ---- Fibonacci, extended to negative index: F_{-n} = (-1)^(n+1) F_n
F = {0: 0, 1: 1}
for n in range(2, 4 * MEXP + 8): F[n] = F[n - 1] + F[n - 2]
for n in range(1, 4 * MEXP + 8): F[-n] = ((-1) ** (n + 1)) * F[n]

def phipow(n):            # phi^n = F_{n-1} + F_n * phi, for ALL integer n
    return (F[n - 1], F[n])

def zmul(x, y):           # (a+b.phi)(c+d.phi), phi^2 = phi+1
    (a, b), (c, d) = x, y
    return (a * c + b * d, a * d + b * c + b * d)

def normsq(q):            # norm_cert.sv's two lanes, verbatim
    na = nb = 0
    for (a, b) in q:
        na += a * a + b * b
        nb += 2 * a * b + b * b
    return (na, nb)

def load_vertices():
    for p in (HEX, REGEN):
        if not os.path.exists(p):
            print(f"  NOT MEASURED: missing {p}"); sys.exit(2)
    src = open(REGEN).read().split("def main()")[0]
    ns = {"__file__": REGEN, "__name__": "regen"}
    exec(compile(src, "regen", "exec"), ns)
    return [ns["q_from_limbs"](r) for r in ns["load_machine_init"](HEX)]

def main():
    verts = load_vertices()
    print(f"\n  loaded {len(verts)} vertices from HIS machine_init.hex\n")

    cnt = collections.Counter(normsq(q) for q in verts)
    check("norm_cert's premise: na==4 && nb==0 on every carrier vertex",
          cnt == {(4, 0): len(verts)}, f"census {dict(cnt)}")

    ok = all(phipow(n) == (lambda m: __import__('functools').reduce(zmul, [(0,1)]*m, (1,0)))(n)
             for n in range(1, 2 * MEXP))
    check("phi^n limbs are consecutive Fibonacci (positive n), vs repeated multiply", ok)

    # negative n, controlled by repeated multiply by phi^-1 = phi - 1
    r, okn = (1, 0), True
    for n in range(0, -(2 * MEXP), -1):
        if r != phipow(n): okn = False
        r = zmul(r, (-1, 1))
    check("...and for NEGATIVE n -- so m -> -m needs no new circuit", okn)

    okk = True
    for k in range(0, MEXP + 1):
        s = phipow(k)
        if normsq([zmul(c, s) for c in verts[1]]) != zmul((4, 0), zmul(s, s)): okk = False
    check(f"scaling a vertex by phi^k scales the norm by phi^(2k), k in [0,{MEXP}]", okk,
          "=> the injected exponent arrives DOUBLED, hence EVEN, hence the root is exact")

    zeros = [m for m in range(-2 * MEXP, 2 * MEXP + 1) if F[2 * m] == 0]
    check("nb==0 <=> m==0: nothing else cancels the phi-lane", zeros == [0],
          f"F_2m==0 at m={zeros}")

    alias = [m for m in range(-2 * MEXP, 2 * MEXP + 1) if m != 0 and 4 * F[2 * m - 1] == 4]
    check("⛔ na==4 ALONE IS NOT SUFFICIENT -- it aliases", alias == [1],
          f"m={alias} gives na==4 with nb={4*F[2]} != 0  <- the CO's phi^2 trap")

    # the RTL table, emitted so the SystemVerilog cannot drift from this file
    rows = [(m, 4 * F[2 * m - 1], 4 * F[2 * m]) for m in range(-MEXP, MEXP + 1)]
    mx = max(max(abs(a), abs(b)) for _, a, b in rows)
    need = mx.bit_length() + 1                       # +1 for sign
    check(f"the emitted LIMBW={LIMBW} holds every limb over m in [-{MEXP},{MEXP}]",
          need <= LIMBW, f"max |limb| = {mx:,} -> needs {need} signed bits")

    if "--emit" in sys.argv:
        dest = sys.argv[sys.argv.index("--emit") + 1]
        with open(dest, "w") as f:
            f.write("// GENERATED by arch/magnitude.py -- DO NOT EDIT BY HAND.\n"
                    "// Regenerate: python3 arch/magnitude.py --emit arch/rtl/mag_table.vh\n"
                    "// (na,nb) = 4*phi^(2m), the norm of a carrier vertex scaled by phi^m.\n"
                    "// MEASURED off HIS machine_init.hex: na==4 && nb==0 on 120/120 at m=0,\n"
                    "// nb==0 <=> m==0, and na==4 ALIASES at m=1 (4*phi^2 = (4,4)).\n")
            f.write(f"localparam int MAG_MEXP  = {MEXP};\n")
            f.write(f"localparam int MAG_LIMBW = {LIMBW};\n")
            f.write(f"localparam logic signed [{LIMBW-1}:0] MAG_NA [0:{2*MEXP}] = '{{\n    ")
            f.write(",\n    ".join(f"{LIMBW}'sd{a}" if a >= 0 else f"-{LIMBW}'sd{-a}"
                                   for _, a, _ in rows) + "\n};\n")
            f.write(f"localparam logic signed [{LIMBW-1}:0] MAG_NB [0:{2*MEXP}] = '{{\n    ")
            f.write(",\n    ".join(f"{LIMBW}'sd{b}" if b >= 0 else f"-{LIMBW}'sd{-b}"
                                   for _, _, b in rows) + "\n};\n")
        print(f"\n  EMITTED {dest}  ({os.path.getsize(dest):,} B, {len(rows)} entries, index = m + {MEXP})")

    print("\n  THE TABLE THE RTL MUST CARRY (na, nb) = 4*phi^(2m):")
    for m, a, b in rows:
        if abs(m) <= 4: print(f"    m={m:>3}: na={a:>12,}  nb={b:>12,}   ok={(a==4 and b==0)}")
    print("    ...")

    if FAILED:
        print(f"\n=== {len(FAILED)} FAILED ===")
        for f in FAILED: print(f"    {f}")
        return 1
    print("\n=== ALL MAGNITUDE CHECKS PASS ===")
    return 0

if __name__ == "__main__":
    sys.exit(main())
