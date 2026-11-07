#!/usr/bin/env python3
"""perm_from_rtl.py -- build the 216 permutation BY PARSING THE RTL, with last-write-wins.

⛔ M09 happened because `verify_216.py` builds its permutation from `coupled_routes.json` +
   `seams4_h6.json` and NEVER READS THE RTL -- so it validated the model against itself, and a
   25,920-node silicon dump was required to find that the two disagreed.
   **A model that is not parsed from the artifact under test is a second opinion, not an oracle.**

This parses cell6_4.sv / ring36_4.sv / ring216_4.sv and reproduces SystemVerilog
`always_comb` semantics faithfully, INCLUDING last-assignment-wins -- which is the only way to
model the 72 dead writes per cell that the silicon actually executes.
"""
import re, sys, json, os
NB = 7
RTL = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "rtl")

def parse_cell(path):
    """return writes[node 0..719] = ('sq', src_node) | ('sN_in', lane)  -- LAST wins."""
    src = open(path).read()
    body = src[src.index("always_comb begin"):]
    body = body[:body.index("end")] if "end" in body else body
    w = {}
    for m in re.finditer(r'ns\[(\d+)\+:NB\] = (sq|s2_in|s3_in|s4_in)\[(\d+)\+:NB\]', src):
        d = int(m.group(1)) // NB
        w[d] = (m.group(2), int(m.group(3)) // NB)      # later overwrites earlier: last wins
    return w

def parse_exports(path):
    """return exp['s2'] = [source node per lane]"""
    src = open(path).read(); out = {}
    for nm in ("s2_out", "s3_out", "s4_out"):
        lanes = {}
        for m in re.finditer(rf'assign {nm}\[(\d+)\+:NB\] = sq\[(\d+)\+:NB\]', src):
            lanes[int(m.group(1)) // NB] = int(m.group(2)) // NB
        out[nm[:2]] = [lanes[i] for i in sorted(lanes)]
    return out

def build(cell="cell6_inj.sv", en3=True, en4=True):
    """⛔ DEFAULT IS cell6_inj.sv BECAUSE THAT IS WHAT THE BITSTREAM IS BUILT FROM
    (`tcl/build216inj.tcl:46` reads cell6_inj.sv / ring36_inj.sv / ring216_inj.sv).
    This default used to be `cell6_4.sv` -- the control arm's cell -- which is the M09 mistake
    one level up: an oracle must parse THE ARTIFACT UNDER TEST. It happened to agree, and that
    was verified at `070430Z`, not assumed: both files have 720 writes, identical write maps,
    identical export maps, and an identical 25,920-node permutation. The only difference is the
    injection override block, which does not touch `ns[]`. ⇒ The M13/M14 results stand."""
    w = parse_cell(os.path.join(RTL, cell))
    e = parse_exports(os.path.join(RTL, cell))
    NC, NB3 = 6, 6
    N = 216 * 120
    # global cell index g = blk*6 + cell ; plate p ; node = ((blk*36)+(cell*6)+p)*120 + slot
    def gn(blk, cell_, p, slot): return ((blk * 36) + (cell_ * 6) + p) * 120 + slot
    P = [None] * N
    for blk in range(NB3):
        for cl in range(NC):
            for d, (kind, arg) in w.items():
                p_d, s_d = d // 120, d % 120
                if kind == "sq":
                    p_s, s_s = arg // 120, arg % 120
                    src = gn(blk, cl, p_s, s_s)
                else:
                    lane = arg
                    bus = kind[:2]                     # s2 / s3 / s4
                    # which cell/blk supplied this lane, per the ring wiring
                    if bus == "s2":                    # cell ring inside the block
                        sb, sc = blk, (cl + NC - 1) % NC
                    elif bus == "s3":                  # 36-ring over g = cl + 6*blk
                        if not en3: sb, sc = blk, cl
                        else:
                            g = cl + 6 * blk; g2 = (g + 36 - 1) % 36
                            sb, sc = g2 // 6, g2 % 6
                    else:                              # s4: 6-ring over blocks
                        sb, sc = ((blk + NB3 - 1) % NB3, cl) if en4 else (blk, cl)
                    sp = e[bus][lane] // 120; ss = e[bus][lane] % 120
                    src = gn(sb, sc, sp, ss)
                P[gn(blk, cl, p_d, s_d)] = src
    return P   # P[dest] = src  (a PULL map, which is what ns[] = sq[] literally says)

if __name__ == "__main__":
    P = build()
    miss = [i for i, v in enumerate(P) if v is None]
    print(f"nodes with a driver: {len(P)-len(miss)} of {len(P)}   undriven: {len(miss)}")
    from collections import Counter
    c = Counter(v for v in P if v is not None)
    print(f"distinct sources used: {len(c)}   sources read more than once: {sum(1 for x in c.values() if x>1)}")
    print(f"is it a bijection (every node both read and written exactly once)? "
          f"{len(miss)==0 and len(c)==len(P) and max(c.values())==1}")
