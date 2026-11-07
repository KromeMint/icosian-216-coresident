#!/usr/bin/env python3
"""gen_cell6.py -- emit cell6/ring36/ring216 for the A+B coresident 216, and make the M09
defect UNEXPRESSIBLE.

    python3 analysis/gen_cell6.py --out rtl/ [--inverse]

⛔⛔⛔ WHY THIS FILE EXISTS. `cell6_4.sv` carried the header "GENERATED" and **no generator was
ever saved** -- 139 files in the build directory and not one of them emitted it. So the M09
defect had no reviewable source. On `070250Z` a full 25,920-coordinate silicon dump found that
`cell6_4.sv` writes **72 nodes per cell more than once** inside one `always_comb`; the later
assignment wins and the earlier is silent dead code. Vivado warns about none of it -- a later
blocking assignment overriding an earlier one is legal SystemVerilog.

⇒ **THE DESIGN WAS NEVER WRONG. THE EMISSION WAS.** Verified against his own artifacts
(`coresident_audit/fiber_incidence.py`, `regenerate_codebook.py`):
  * the four seam sets are each **2 whole RIGHT-H6 fibers**, pairwise disjoint, 48 of 120 slots;
  * `DEST` (from `coupled_routes.json`) is a **bijection on 0..119**;
  * therefore the 120 per-plate destinations are a permutation and **a faithful generator cannot
    collide.** `cell6_4.sv` simply used the wrong slot list for `s3_out`.

⇒ **SO THE FIX IS AN ASSERTION, NOT A REDESIGN.** This generator refuses to emit unless every
plate's destination multiset is exactly `0..119`, each exactly once. A generator that *can* emit
a double write is the defect; the file it produced is only the symptom.

⚑ RIGHT fibers, not left: `R_g6` commutes with the tick, `L_g6` does not (measured, both ways).
  Whole right fibers are what give `P.R~ = R~.P` -- equivariance 2,160 -> 0.
⚑ `--inverse` emits the transposed wiring (`ns[src] = sq[dest]`). Measured `070300Z`: the forward
  direction has 72 destructive double-writes per cell, the transpose has **zero**, because a
  repeated READ is fanout and a repeated WRITE discards. The CO's "216 up and 216 down."
"""
import json, os, sys, argparse

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
ICOS = os.path.expanduser("~/icosian-lattice-computer")
NB, NPL, NSLOT = 7, 6, 120


def load(destfile=None):
    """⛔⛔ `--inverse` TRANSPOSES THE WIRING AND THAT IS THE WRONG MECHANISM.
    MEASURED `071415Z`: the transpose passes the per-plate gate 720/720 and then loses
    6,480 of 25,920 nodes at 216 scale (6,480 sources read twice, 5,730 fixed points).
    ⚑ THE GEOMETRY ALREADY PROVIDES THE DOWN ARM: g5bar.q.g6bar == C^-1, measured 120/120.
      The inverse is the SAME generator with CONJUGATED LITERALS -- i.e. the same seam
      sets and the same plumbing code, with DEST' = C^-1 instead of DEST = C.
      (And `DEST == C` exactly, 120/120, so the table IS the tick.)
    ⇒ use `--dest analysis/coupled_routes_inv.json`, NOT `--inverse`."""
    R = json.load(open(destfile if destfile else f"{ICOS}/plate1/coupled_routes.json"))
    DEST = {s: d for s, d in R["local"]}
    for s, d in R["cross"]:
        DEST[s] = d
    S = json.load(open(f"{REPO}/seams4_h6.json"))
    return DEST, {k: sorted(S[k]) for k in ("SEAM1", "SEAM2", "SEAM3", "SEAM4")}


def check_inputs(DEST, S):
    """Every one of these is a precondition the M09 defect violated downstream."""
    errs = []
    if sorted(DEST.keys()) != list(range(NSLOT)):
        errs.append("DEST is not defined on every slot 0..119")
    if sorted(DEST.values()) != list(range(NSLOT)):
        errs.append("DEST is NOT A BIJECTION on 0..119 -- the tick would lose or duplicate state")
    allslots = [x for k in S for x in S[k]]
    if len(allslots) != len(set(allslots)):
        dupes = sorted({x for x in allslots if allslots.count(x) > 1})
        errs.append(f"seam sets OVERLAP on slots {dupes} -- this is the M09 root cause")
    for k, v in S.items():
        if len(v) != 12:
            errs.append(f"{k} has {len(v)} slots, expected 12")
    if errs:
        raise SystemExit("INPUT CHECK FAILED:\n  " + "\n  ".join(errs))
    print(f"  input check PASS: DEST bijective on 0..119; "
          f"4 seams x 12 slots, pairwise disjoint, {len(set(allslots))} of 120 slots used")


def plan(DEST, S, inverse=False, rev=False, down=False):
    """Return writes[plate] = list of (dest_slot, kind, arg).

    kind 'local' -> source is this cell's own sq at (plate, src_slot)
    kind 's2'/'s3'/'s4' -> source is the seam import bus
    SEAM1 is the plate ring and stays INSIDE the cell: it advances the plate index locally.
    """
    seam_of = {}
    for k, v in S.items():
        for s in v:
            seam_of[s] = k
    writes = {p: [] for p in range(NPL)}
    for p in range(NPL):
        for s in range(NSLOT):
            d = DEST[s]
            # ⛔⛔ `down` TESTS SEAM MEMBERSHIP ON THE *DESTINATION* SLOT, AND IT IS DERIVED,
            #   NOT GUESSED. Two wrong mechanisms came first, both gated:
            #     --inverse (transpose)         -> lost 6,480 of 25,920 nodes
            #     --dest C^-1 (+/- --rev)       -> valid bijection, correct census, and
            #                                      down o up != identity, 0/25,920 agreement
            #   Then I derived the TRUE inverse's requirement from the forward permutation
            #   itself (`071440Z`): the slot map is uniformly Cinv, but the plate/cell/block
            #   step depends on the seam of the DESTINATION slot. Reason: the forward edge
            #   was d -> s across seam_of[d], so the inverse's step at source s is governed
            #   by seam_of[DEST[s]], reversed.
            k = seam_of.get(d if down else s)
            if k is None:
                writes[p].append((d, "local", (p, s)))
            elif k == "SEAM1":
                # plate ring: the value lands on the NEXT plate, same cell.
                # ⛔⛔ `rev` REVERSES IT, and that is the OTHER HALF OF THE INVERSE.
                #   MEASURED `071435Z`: building with DEST = C^-1 alone gave a valid
                #   bijection with the correct census {30:540, 90:36, 180:36} -- and
                #   `down o up != identity`, 0 of 25,920 agreement. The 216 permutation
                #   is (slot tick) (x) (plate advance); inverting only the SLOT half is
                #   not an inverse. The seam advance must reverse too.
                step = (p - 1) if (rev or down) else (p + 1)
                writes[step % NPL].append((d, "local", (p, s)))
            else:
                # leaves the cell: the destination plate's slot d is fed by the import bus
                lane = S[k].index(d if down else s)
                # ⚑ carry the SOURCE SLOT `s` alongside the lane. The inverse needs it:
                #   forward is  slot s --bus lane--> slot d, so the inverse is
                #   slot d --bus lane--> slot s. The DESTINATION of the inverse is `s`.
                writes[p].append((d, k.lower().replace("seam", "s"), (p, lane, s)))
    if inverse:
        inv = {p: [] for p in range(NPL)}
        for p, ws in writes.items():
            for d, kind, arg in ws:
                if kind == "local":
                    sp, ss = arg
                    inv[sp].append((ss, "local", (p, d)))
                else:
                    # ⛔⛔ THE BUG THE GATE CAUGHT, and it was mine: this used `arg[1]`,
                    #   the BUS LANE (0..11), as a destination SLOT (0..119). The gate
                    #   reported slots 0,1,6,7,8,9 written 3-4x and 29 slots never
                    #   written -- lane indices colliding in slot space. The correct
                    #   inverse destination is the forward SOURCE SLOT.
                    _p, _lane, _src = arg
                    inv[_p].append((_src, kind, (_p, _lane)))
        writes = inv
    return writes


def assert_216_bijection(cellfile, tag):
    """⛔⛔ THE PER-PLATE GATE IS NECESSARY BUT NOT SUFFICIENT. MEASURED `071415Z`:
    --inverse PASSED assert_bijection (720/720, every plate writes 0..119 once) and the
    emitted file is NOT a bijection at 216 scale and NOT C^-1:
        inv o fwd == identity ?  False
        agreement with fwd    :  0 of 25,920
        orbits {1: 5730, 2: 2460, 3: 750, 4: 780, 6: 216, 7: 216, 10: 432, 37: 36, 40: 36}
    5,730 FIXED POINTS -- a broken permutation.
    The per-plate check sees only slots WITHIN a cell. It cannot see wrong seam plumbing
    ACROSS cells, which is where the inverse's error actually lives. So the real gate is
    the 25,920-node assembly, through the RTL parser, same as the silicon oracle."""
    import collections
    sys.path.insert(0, HERE)
    from perm_from_rtl import build as _b
    P = _b(cellfile)
    if any(v is None for v in P):
        raise SystemExit(f"⛔ 216 GATE FAILED ({tag}): undriven nodes")
    c = collections.Counter(P)
    if len(c) != len(P) or max(c.values()) != 1:
        dup = sum(1 for v in c.values() if v > 1)
        raise SystemExit(f"⛔ 216 GATE FAILED ({tag}): NOT a bijection on 25,920 -- "
                         f"{dup} sources read more than once, {len(P)-len(c)} nodes lost")
    F = [0]*len(P)
    for d, sr in enumerate(P):
        F[sr] = d
    seen = [False]*len(P); orb = collections.Counter()
    for n in range(len(P)):
        if seen[n]:
            continue
        L, x = 0, n
        while not seen[x]:
            seen[x] = True; x = F[x]; L += 1
        orb[L] += 1
    print(f"  216 GATE PASS ({tag}): bijection on 25,920, orbits {dict(sorted(orb.items()))}")
    return orb


def assert_bijection(writes, tag):
    """⛔ THE PER-PLATE GATE. Necessary, NOT sufficient -- see assert_216_bijection."""
    bad = []
    for p in range(NPL):
        dests = [d for d, _, _ in writes[p]]
        seen = {}
        for d in dests:
            seen[d] = seen.get(d, 0) + 1
        dbl = {d: c for d, c in seen.items() if c > 1}
        missing = [d for d in range(NSLOT) if d not in seen]
        if dbl or missing:
            bad.append((p, dbl, missing))
    if bad:
        lines = [f"⛔ DESTINATION CHECK FAILED ({tag}) -- refusing to emit."]
        for p, dbl, missing in bad[:3]:
            lines.append(f"   plate {p}: {len(dbl)} slot(s) written MORE THAN ONCE {dict(list(dbl.items())[:6])}")
            lines.append(f"            {len(missing)} slot(s) never written {missing[:6]}")
        lines.append("   This is exactly the M09 defect: in an always_comb the LAST write wins and")
        lines.append("   the earlier one becomes silent dead code. Fix the seam sets, not this check.")
        raise SystemExit("\n".join(lines))
    print(f"  destination check PASS ({tag}): every plate writes each of 0..119 exactly once")


def emit_cell(writes, S, inverse, modname="cell6"):
    L = []
    A = L.append
    A("// GENERATED by analysis/gen_cell6.py -- DO NOT HAND-EDIT.")
    A(f"// direction: {'INVERSE (transposed wiring)' if inverse else 'FORWARD'}")
    A("// Every plate's 120 destinations are asserted to be a bijection on 0..119 at generation")
    A("// time. M09: the previous hand-generated cell6_4.sv wrote 72 nodes per cell TWICE, and")
    A("// the earlier assignment was silent dead code. That cannot be emitted from here.")
    A("//   SEAM1 (12 slots) advances the plate INSIDE this cell.")
    A("//   SEAM2 / SEAM3 / SEAM4 (12 slots x 6 plates = 504 bits each) leave via ports.")
    A("// Seam sets are 2 whole RIGHT-H6 fibers each: R_g6 commutes with the tick, L_g6 does not.")
    A("`default_nettype none")
    # ⛔ THE MODULE NAME IS A PARAMETER BECAUSE ring36_inj.sv INSTANTIATES `cell6_inj`, NOT
    # `cell6`. Emitting `module cell6` produces a file that is NOT a drop-in and the build fails
    # at elaboration. Measured 070500Z. Generate with --module cell6_inj to swap it in.
    A(f"module {modname} #(parameter int NB=7, parameter int GID=0, parameter bit HAS_INJ=1'b0) (")
    A("    input  var logic clk, input var logic enable,")
    A("    input  var logic inj_fire,")
    A("    input  var logic [2:0] inj_plate, input var logic [6:0] inj_slot,")
    A("    input  var logic [NB-1:0] inj_val,")
    for s in ("2", "3", "4"):
        A(f"    input  var logic [503:0] s{s}_in,  output var logic [503:0] s{s}_out,")
    A("    input  var logic [2:0] rd_plate, input var logic [6:0] rd_slot,")
    A("    output var logic [NB-1:0] rd_q);")
    A(f"  localparam int NPL={NPL}, N=NPL*{NSLOT};")
    A("  logic [N*NB-1:0] sq, ns, ov;")
    A("  integer p,k;")
    A("  initial begin")
    A("    for (p=0;p<NPL;p=p+1) for (k=0;k<120;k=k+1)")
    A("      sq[(p*120+k)*NB +: NB] = (k==0)?((GID*NPL+p)%128):(k==1)?((GID*NPL+p)/128):(((k*37)+11)%128);")
    A("  end")
    # seam exports
    for key, nm in (("SEAM2", "s2"), ("SEAM3", "s3"), ("SEAM4", "s4")):
        for p in range(NPL):
            for lane, s in enumerate(S[key]):
                A(f"  assign {nm}_out[{(p*12+lane)*NB}+:NB] = sq[{(p*120+s)*NB}+:NB];")
    A("  always_comb begin")
    A("    ns='0;")
    for p in range(NPL):
        for d, kind, arg in sorted(writes[p]):
            if kind == "local":
                sp, ss = arg
                A(f"    ns[{(p*120+d)*NB}+:NB] = sq[{(sp*120+ss)*NB}+:NB];")
            else:
                pp, lane = arg[0], arg[1]
                A(f"    ns[{(p*120+d)*NB}+:NB] = {kind}_in[{(pp*12+lane)*NB}+:NB];")
    A("  end")
    A("  generate if (HAS_INJ) begin : g_inj")
    A("    always_comb begin")
    A("      ov = ns;")
    A("      for (int pp=0; pp<NPL; pp++)")
    A("        for (int kk=0; kk<120; kk++)")
    A("          if (inj_fire && inj_plate==pp[2:0] && inj_slot==kk[6:0])")
    A("            ov[(pp*120+kk)*NB +: NB] = inj_val;")
    A("    end")
    A("  end else begin : g_noinj")
    A("    assign ov = ns;")
    A("  end endgenerate")
    A("  always_ff @(posedge clk) if (enable) sq <= ov;")
    A("  logic [NB-1:0] pw [0:NPL-1];")
    A("  genvar gp;")
    A("  generate for (gp=0;gp<NPL;gp=gp+1) begin: rdp")
    A("    logic [NB-1:0] w; integer kk;")
    A("    always_comb begin w='0; for(kk=0;kk<120;kk=kk+1) if (rd_slot==kk[6:0]) w=sq[(gp*120+kk)*NB +: NB]; end")
    A("    logic [NB-1:0] r; always_ff @(posedge clk) r<=w; assign pw[gp]=r;")
    A("  end endgenerate")
    A("  logic [NB-1:0] sel; integer q;")
    A("  always_comb begin sel='0; for(q=0;q<NPL;q=q+1) if (rd_plate==q[2:0]) sel=pw[q]; end")
    A("  always_ff @(posedge clk) rd_q <= sel;")
    A("endmodule")
    A("`default_nettype wire")
    return "\n".join(L) + "\n"


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default=None, help="directory to write cell6.sv into")
    ap.add_argument("--inverse", action="store_true",
                    help="⛔ DEPRECATED: transposes the wiring and loses 6,480 nodes at 216 "
                         "scale. Use --dest with a C^-1 table instead.")
    ap.add_argument("--down", action="store_true",
                    help="build the DOWN arm: seam membership tested on the DESTINATION "
                         "slot and the step reversed. DERIVED from the forward perm, not "
                         "guessed -- use WITH --dest coupled_routes_inv.json.")
    ap.add_argument("--rev", action="store_true",
                    help="reverse the seam advance (plate p-1 instead of p+1). Required "
                         "together with --dest for a TRUE inverse: the 216 perm is "
                         "(slot tick) x (plate advance) and both halves must invert.")
    ap.add_argument("--dest", default=None,
                    help="route table to build from. analysis/coupled_routes_inv.json is "
                         "DEST = C^-1, which is the DOWN ARM (g5bar.q.g6bar == C^-1, 120/120).")
    ap.add_argument("--module", default="cell6",
                    help="emitted module name. Use cell6_inj to drop into ring36_inj.sv.")
    ap.add_argument("--name", default=None, help="output filename (default derived)")
    a = ap.parse_args()
    DEST, S = load(a.dest)
    _dir = ("INVERSE(transpose)" if a.inverse else
            ("DOWN(C^-1 + dest-seam test)" if (a.dest and a.down) else
             ("DOWN(C^-1 + reversed seams)" if (a.dest and a.rev) else
             ("DOWN(C^-1 table only)" if a.dest else
              ("FORWARD(reversed seams)" if a.rev else "FORWARD")))))
    print(f"gen_cell6.py  direction={_dir}")
    check_inputs(DEST, S)
    w = plan(DEST, S, a.inverse, a.rev, a.down)
    assert_bijection(w, "INVERSE" if a.inverse else "FORWARD")
    txt = emit_cell(w, S, a.inverse, a.module)
    nwrite = sum(len(v) for v in w.values())
    print(f"  emitted {nwrite} ns[] writes over {NPL} plates ({nwrite//NPL} per plate)")
    if a.out:
        fn = a.name or ("cell6_inverse.sv" if a.inverse else "cell6_fwd.sv")
        p = os.path.join(a.out, fn)
        open(p, "w").write(txt)
        print(f"  wrote {p}  ({len(txt)} B)")
        # ⛔ THE REAL GATE, run on the file just written.
        assert_216_bijection(fn, _dir)
    else:
        print("  (no --out given; not writing)")


if __name__ == "__main__":
    main()
