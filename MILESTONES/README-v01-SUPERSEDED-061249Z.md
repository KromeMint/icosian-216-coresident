# icosian-216-coresident

The 216-plate icosian machine: four coresident seam levels, string quaternions carried by
pointer, golden arithmetic, **0 DSP everywhere**. Measurements, benchmarks and RTL.

**Separate from** `icosian-lattice-computer` (the September 72-plate silicon build and the
proven hierarchical generator, which this does not replace) and `fib-icosian-architecture`
(the conventional-arithmetic reference decoders used here only as controls).

## Read this first

**[`THE_216_MACHINE_AND_ITS_BENCHMARKS.md`](THE_216_MACHINE_AND_ITS_BENCHMARKS.md)** — the
full document. Every figure is tagged MEASURED / MODEL / NOT MEASURED, and Part 6 lists
what is unmeasured, Part 7 the error rate.

## Headline results

```
H1 CONFIRMED, exhaustive over all 25,920 nodes, 0 failures:
  slot(P(x)) == C(slot(x))   the local quaternion label obeys the native tick EVERYWHERE,
                             including at every seam crossing. Seams move only the SHEET.

P^30 is a PURE SHEET MAP -- local label preserved on 100% of every population:
  len  30  P^30 order 1   1 plate     62.5% of nodes    antipode at t=15
  len  90  P^30 order 3   3 plates    12.5% of nodes    antipode at t=45
  len 180  P^30 order 6   6 plates    25.0% of nodes    same q, other plate at t=90
  => the 90- and 180-cycles are 3-sheet and 6-sheet COVERINGS of the one 30-clock.
     They are not broken; 25% of nodes fold as a PLATE involution with q fixed.

MODE A+B, POST-ROUTE -- both organizations coresident, timing met:
  50,538 LUT (43.15%) · 183,253 FF (78.23%) · 0 CARRY8 · 0 DSP · 0 BRAM
  WNS +1.766 -> 309.2 MHz · 0 unrouted · 2.077 W total / 1.780 W dynamic
  vs the single-organization baseline ring216_sp3: +29 LUT (0.057%), same FF, same DSP.
  => BOTH organizations + exact right-H6 equivariance + the independent sheet recurrence
     fit one KV260 at zero marginal cost. 72 of 120 slots still free.

FABRIC, all 0 DSP:
  cell36      6x6     36 plates   6,097 LUT ·  30,499 FF · LL 0 · 322.7 MHz routed
  cell36s3    3 seams 36 plates   6,097 LUT ·  30,499 FF -- DIGIT-IDENTICAL: a seam is free
  ring216_sp3 6x6x6  216 plates  50,570 LUT · 183,253 FF · routed 298.3 MHz
  dipole_field N=120             13,349 LUT ·       0 FF · routed · 0.339 W
  norm_cert W=3                      97 LUT ·       0 FF · routed · 0.002 W DYNAMIC

RIGHT-H6 EQUIVARIANCE -- the slot choice is NOT free:
  R~(p,q) = (p, q*g6)    N_fail = #{x : P(R~(x)) != R~(P(x))} over all 25,920 states
    clock-orbit SEAM4   2,160 failures (1,080 in SEAM4, 1,080 where R6 lands in it)
    whole-H6   SEAM4        0 failures
    control L_g6       25,920 failures -- the instrument can fail
  => identical cycle statistics, DIFFERENT global symmetry. Build seams from WHOLE
     right-H6 fibers, not from clock orbits.

ARITHMETIC: the discriminator is where the constant lives.
  parameter literal -> folds at elaboration ->  44 LUT ·  0 DSP
  runtime operand   -> infers a multiplier  -> 341 LUT · 16 DSP
```

## Layout

```
  THE_216_MACHINE_AND_ITS_BENCHMARKS.md   the full document
  HAILO_H30_Multisheet_Carrier_Technical_Handoff.md   the analysis request answered above
  rtl/        dipole_cert, dipole_field, norm_cert, fold_cell, fib_lane_shift,
              fib_difftree, obs_clocked, wrappers, manip216_top (skeleton)
  benches/    Verilator testbenches, each with a firing negative control
  tcl/        Vivado synthesis/implementation scripts
  console/    manip_console.py -- the manipulation terminal + VIO probe map
  reports/    utilization and power reports, as produced
  seams4.json perm_cell6.txt   the seam edge sets and the recovered route table
  retired/    SEE BELOW -- kept for provenance, DO NOT BUILD
```

## retired/ — what is in there and why

```
  cell6_native.sv     a payload RIDING the tick. Wrong object: there is no payload.
                      The state is the information; perturbing it is the write.
  native216.sv        FLAT 216. One module, 25,920 computed index expressions.
                      Ate 10 GB in 56 s and stalled past elaboration. Killed.
  native216h.sv       hierarchical, but the seam-in paths are STUBBED (assign sin=0).
                      Ports exist, cells do not receive. NOT a coupled machine.
  fib_carrier_lane.sv indexed read AND write. Never cleared area optimization in 11 min.
  fold_cell2.sv       shift-chain load. Saved 12 LUT of 12,237 and cost 2,304 FF.
```

## Reproduce

```
  source /tools/Xilinx/<ver>/Vivado/settings64.sh
  vivado -mode batch -source tcl/<script>.tcl
  verilator --binary --timing -Wno-WIDTH -Wno-TIMESCALEMOD -Wno-LATCH \
            -Wno-UNOPTFLAT -Wno-MULTIDRIVEN --unroll-count 512 \
            --top-module <tb> rtl/<dut>.sv benches/<tb>.sv
  python3 console/manip_console.py
```

Flat 216 tops stall past elaboration; use the hierarchical chain in
`icosian-lattice-computer/plate1/` (`ring216_sp3_top -> ring36_sp3 -> cell6_sp3`).

## Carried forward from the September silicon build — do not drop these

1. **Sequential reduction.** A combinational accumulate over N cells is a ripple cone that
   detonated Vivado's Cross-Boundary & Area Optimization: a **>9 hour stall** in September,
   and the same phase ground a flat 216 for 11 minutes twice here.
2. **Reset-independent power-up one-shot.** The PL reset does **not** pulse after the
   bitstream is programmed; a reset-only seed load leaves every cell at its power-up value.
3. **Self-seed from a baked slot** — no N:1 seed mux.
4. **Popcount / XOR-index checksum readout** — no N:1 read mux.
