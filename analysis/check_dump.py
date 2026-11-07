#!/usr/bin/env python3
"""check_dump.py -- compare a silicon dump against P^N(seed), where P is PARSED FROM THE RTL.

    python3 analysis/check_dump.py <dump.txt> [--ticks N]

⛔ THE ORACLE IS `perm_from_rtl.py`, NOT `seams4_h6.json`. M09 cost a bitstream to learn that a
   model not parsed from the artifact under test is a second opinion, not an oracle.

⛔ THIS SCRIPT PLANTS A POSITIVE CONTROL AND REFUSES TO REPORT A PASS UNLESS THE CONTROL FIRED.
   An audit that can pass dirty is not an audit: if a corrupted copy of the dump still scored
   100%, the comparison is vacuous (wrong seed, wrong N, wrong indexing) and the clean 100% means
   nothing. Both lines are printed; read them together.

⚑ Handles a STRIDED dump (STRIDE>1 in hw_console.tcl). A strided dump is a SUBSAMPLE and is
   labelled as such -- it is never a 25,920/25,920 result.
"""
import sys, os, argparse
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from perm_from_rtl import build

NB, NSLOT = 7, 120


def seed_value(gp, k):
    """The cell6 initial block, verbatim: GID = blk*6+cell, NPL=6, so GID*NPL+p == gp."""
    if k == 0:
        return gp % 128
    if k == 1:
        return gp // 128
    return ((k * 37) + 11) % 128


def read_dump(path):
    """-> {(gp, slot): value}, plus the TICKS_DONE the hardware reported."""
    d, ticks = {}, None
    for ln in open(path):
        if ln.startswith("#"):
            if "TICKS_DONE=" in ln:
                ticks = int(ln.split("TICKS_DONE=")[1].split()[0])
            continue
        f = ln.split()
        if len(f) != 5:
            continue
        blk, cell, plt, slot, v = (int(x) for x in f)
        d[(blk * 36 + cell * 6 + plt, slot)] = v
    return d, ticks


def expected(nticks):
    """state_N[x] = seed[P^N(x)] -- P is the PULL map ns[dest] = sq[src]."""
    P = build()
    if any(v is None for v in P):
        raise SystemExit("⛔ the RTL oracle has undriven nodes -- fix that before comparing")
    cur = list(range(len(P)))
    for _ in range(nticks):
        cur = [P[x] for x in cur]
    return {(n // NSLOT, n % NSLOT): seed_value(cur[n] // NSLOT, cur[n] % NSLOT)
            for n in range(len(P))}


def score(dump, exp):
    hit = sum(1 for k, v in dump.items() if exp.get(k) == v)
    return hit, len(dump)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dump")
    ap.add_argument("--ticks", type=int, default=None,
                    help="override; default is the TICKS_DONE the hardware reported")
    a = ap.parse_args()

    dump, hw_ticks = read_dump(a.dump)
    n = a.ticks if a.ticks is not None else hw_ticks
    if n is None:
        raise SystemExit("⛔ no TICKS_DONE in the dump and no --ticks given. NOT MEASURED.")
    src = "hardware TICKS_DONE" if a.ticks is None else "--ticks override"
    full = 216 * NSLOT
    print(f"dump  : {a.dump}")
    print(f"nodes : {len(dump)} of {full}" + ("   ⚠ SUBSAMPLE (strided)" if len(dump) < full else "   FULL"))
    print(f"ticks : {n}  (from {src})")

    exp = expected(n)
    hit, tot = score(dump, exp)

    # ⛔ POSITIVE CONTROL -- corrupt one node and require the score to drop.
    ctl = dict(dump)
    k0 = next(iter(ctl))
    ctl[k0] = (ctl[k0] + 1) % 128
    chit, _ = score(ctl, exp)

    print(f"\nCONTROL : one node corrupted -> {chit}/{tot}"
          f"   {'FIRED (comparison is live)' if chit < hit else '⛔ DID NOT FIRE'}")
    print(f"RESULT  : {hit}/{tot} = {100.0*hit/tot:.3f}%")

    if chit >= hit:
        raise SystemExit("\n⛔⛔ THE POSITIVE CONTROL DID NOT FIRE. The comparison is not testing\n"
                         "    anything -- do NOT report the percentage above. Fix the comparator.")
    if hit == tot:
        print(f"\n⚑ MATCH: all {tot} sampled nodes equal P^{n}(seed) from the RTL-parsed oracle.")
        return 0
    bad = [(k, dump[k], exp.get(k)) for k in dump if exp.get(k) != dump[k]]
    print(f"\n⛔ MISMATCH on {len(bad)} nodes ({100.0*len(bad)/tot:.3f}%). First 10:")
    print(f"   {'plate':>6} {'slot':>5} {'silicon':>8} {'oracle':>7}")
    for (gp, s), got, want in sorted(bad)[:10]:
        print(f"   {gp:>6} {s:>5} {got:>8} {want if want is not None else '-':>7}")
    pl = sorted({gp for (gp, _), _, _ in bad})
    print(f"   mismatching plates: {len(pl)} of 216   slots: {len({s for (_, s), _, _ in bad})} of "
          f"{len({s for (_, s) in dump})} sampled")
    return 1


if __name__ == "__main__":
    sys.exit(main())
