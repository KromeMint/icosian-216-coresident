#!/usr/bin/env python3
"""check_dump.py -- compare a silicon dump against P^N(seed), where P is PARSED FROM THE RTL.

    python3 analysis/check_dump.py <dump.txt> [--ticks N] [--cell cell6_inj.sv|cell6_fwd_inj.sv]

    Historical captures default to cell6_inj.sv. Pass --cell cell6_fwd_inj.sv for M16.
    --require-rtl-sha256 can pin the exact source bytes in a recorded verification.

⛔ THE ORACLE IS `perm_from_rtl.py`, NOT `seams4_h6.json`. M09 cost a bitstream to learn that a
   model not parsed from the artifact under test is a second opinion, not an oracle.

⛔ THIS SCRIPT PLANTS A POSITIVE CONTROL AND REFUSES TO REPORT A PASS UNLESS THE CONTROL FIRED.
   An audit that can pass dirty is not an audit: if a corrupted copy of the dump still scored
   100%, the comparison is vacuous (wrong seed, wrong N, wrong indexing) and the clean 100% means
   nothing. Both lines are printed; read them together.

⚑ Handles a STRIDED dump (STRIDE>1 in hw_console.tcl). A strided dump is a SUBSAMPLE and is
   labelled as such -- it is never a 25,920/25,920 result.
"""
import sys, os, argparse, hashlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from perm_from_rtl import build, RTL

CELL_CHOICES = ("cell6_inj.sv", "cell6_fwd_inj.sv")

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


def expected(nticks, inj=None, cell="cell6_inj.sv"):
    """state_N[x] = seed[P^N(x)] -- P is the PULL map ns[dest] = sq[src].

    With injection (inj = (global_node, value)) the hardware contract is ONE post-tick override
    on TICK 1 ONLY: ring216_inj samples inj_arm at run start, so `armed` is high for the first
    tick and cleared after it, and cell6_inj applies `ov = ns` then overrides. Therefore

        state_1[x] = val                     if x == inj_node
                   = seed[P[x]]              otherwise
        state_N[x] = state_1[P^(N-1)[x]]

    ⇒ state_N[x] = val if P^(N-1)[x] == inj_node else seed[P^N[x]]

    ⛔ This is the contract Jip caught the old console violating: holding inj_en high across the
       whole run smears inj_val along the orbit while the oracle predicts ONE node.
    """
    P = build(cell=cell)
    if any(v is None for v in P):
        raise SystemExit("⛔ the RTL oracle has undriven nodes -- fix that before comparing")
    if inj is None:
        cur = list(range(len(P)))
        for _ in range(nticks):
            cur = [P[x] for x in cur]
        return {(n // NSLOT, n % NSLOT): seed_value(cur[n] // NSLOT, cur[n] % NSLOT)
                for n in range(len(P))}
    node, val = inj
    cur = list(range(len(P)))                     # after this loop cur[x] = P^(N-1)[x]
    for _ in range(max(nticks - 1, 0)):
        cur = [P[x] for x in cur]
    out = {}
    for n in range(len(P)):
        y = cur[n]
        if nticks >= 1 and y == node:
            out[(n // NSLOT, n % NSLOT)] = val
        else:
            z = P[y] if nticks >= 1 else y
            out[(n // NSLOT, n % NSLOT)] = seed_value(z // NSLOT, z % NSLOT)
    return out


def orbit_len(node, cell="cell6_inj.sv"):
    P = build(cell=cell)
    F = [0] * len(P)
    for d, s in enumerate(P):
        F[s] = d
    n, x = 1, F[node]
    while x != node:
        n += 1
        x = F[x]
    return n


def score(dump, exp):
    hit = sum(1 for k, v in dump.items() if exp.get(k) == v)
    return hit, len(dump)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("dump")
    ap.add_argument("--cell", choices=CELL_CHOICES, default="cell6_inj.sv",
                    help="RTL source being verified; historical default is cell6_inj.sv. "
                         "M16 forward capture requires --cell cell6_fwd_inj.sv")
    ap.add_argument("--require-rtl-sha256", metavar="HEX",
                    help="refuse to compare unless the selected cell file has this exact SHA-256")
    ap.add_argument("--ticks", type=int, default=None,
                    help="override; default is the TICKS_DONE the hardware reported")
    ap.add_argument("--inject", nargs=4, type=int, metavar=("BLK", "PLATE", "SLOT", "VAL"),
                    help="expect ONE post-tick override on tick 1. BLK selects the block; the "
                         "injectable cell in block b is cell b (ring216_inj passes INJ_CELL(b)), "
                         "so the global plate is blk*36 + blk*6 + PLATE.")
    a = ap.parse_args()

    cell_path = os.path.join(RTL, a.cell)
    with open(cell_path, "rb") as fh:
        cell_sha256 = hashlib.sha256(fh.read()).hexdigest()
    if a.require_rtl_sha256 and cell_sha256.lower() != a.require_rtl_sha256.lower():
        raise SystemExit("⛔ RTL SHA-256 MISMATCH: selected " + a.cell + " has " + cell_sha256
                         + "; required " + a.require_rtl_sha256)

    dump, hw_ticks = read_dump(a.dump)
    n = a.ticks if a.ticks is not None else hw_ticks
    if n is None:
        raise SystemExit("⛔ no TICKS_DONE in the dump and no --ticks given. NOT MEASURED.")
    src = "hardware TICKS_DONE" if a.ticks is None else "--ticks override"
    full = 216 * NSLOT
    print(f"dump  : {a.dump}")
    print(f"oracle: {a.cell}  (RTL-parsed, last-write-wins)")
    print(f"sha256: {cell_sha256}  (selected RTL source bytes)")
    print(f"nodes : {len(dump)} of {full}" + ("   ⚠ SUBSAMPLE (strided)" if len(dump) < full else "   FULL"))
    print(f"ticks : {n}  (from {src})")

    inj = None
    if a.inject:
        blk, plate, slot, val = a.inject
        gp = blk * 36 + blk * 6 + plate          # INJ_CELL(b) == b: the diagonal
        node = gp * NSLOT + slot
        ol = orbit_len(node, cell=a.cell)
        print(f"inject: blk {blk} -> cell {blk}, plate {plate} => global plate {gp}, slot {slot}")
        print(f"        global node {node}, value {val}, orbit length {ol}"
              + ("" if ol == 180 else f"   ⚠ NOT a 180-cycle site"))
        if n >= 1 and ol in (30, 90) and n % 90 == 0:
            print(f"  ⛔ DEGENERATE: P^{n} fixes every {ol}-cycle node. This test proves nothing.")
        inj = (node, val)

    exp = expected(n, inj, cell=a.cell)
    hit, tot = score(dump, exp)

    # ⛔ POSITIVE CONTROL -- corrupt one node and require the score to drop.
    ctl = dict(dump)
    k0 = next(iter(ctl))
    ctl[k0] = (ctl[k0] + 1) % 128
    chit, _ = score(ctl, exp)

    print(f"\nCONTROL : one node corrupted -> {chit}/{tot}"
          f"   {'FIRED (comparison is live)' if chit < hit else '⛔ DID NOT FIRE'}")
    print(f"RESULT  : {hit}/{tot} = {100.0*hit/tot:.3f}%")

    if inj:
        # ⛔ SMEAR DETECTOR. A single-tick override puts the value on ONE node. An override held
        #    across the whole run puts it on one node PER TICK along the orbit. Count, don't trust.
        node, val = inj
        got = sum(1 for v in dump.values() if v == val)
        want = sum(1 for v in exp.values() if v == val)
        print(f"SMEAR   : nodes holding {val} -> silicon {got}, oracle {want}", end="")
        if got > want:
            print(f"   ⛔⛔ SMEAR: {got-want} EXTRA. The override was held across more than one"
                  f" tick -- that is the exact defect the fabric sequencer exists to prevent.")
        elif got < want:
            print(f"   ⛔ FEWER than predicted -- the injection may not have fired at all.")
        else:
            print("   OK (single-tick override confirmed by count)")

    if chit >= hit:
        raise SystemExit("\n⛔⛔ THE POSITIVE CONTROL DID NOT FIRE. The comparison is not testing\n"
                         "    anything -- do NOT report the percentage above. Fix the comparator.")
    if hit == tot:
        print(f"\n⚑ MATCH: all {tot} sampled nodes equal P^{n}(seed) from {a.cell} (sha256 {cell_sha256}).")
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
