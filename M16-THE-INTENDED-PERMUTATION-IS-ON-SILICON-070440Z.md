% IAM / ring216_inj (FORWARD CELL) — THE INTENDED PERMUTATION IS ON SILICON
% the 36 ninety-cycles restored · hold closed on the FIRST route · M09 fully closed
% `070440Z NOV 26` · KromeMint/icosian-216-coresident · M16

# The result

`cell6_fwd_inj.sv` built, routed, programmed and verified on the KV260 at a register-verified
**99.999 MHz**, full 25,920-node dump.

```
GATE_FF_COUNT    184,555  vs required 181,440   ratio 1.0172  -> nothing pruned
GATE_SRL_COUNT         0        GATE_DSP_COUNT        0
WNS  +4.469 ns     WHS  +0.010 ns     TIMING_GATE PASS
TICKS_COMMANDED 9  TICKS_DONE 9  BUSY 0   (read back from the fabric sequencer)

  vs the FORWARD oracle (cell6_fwd_inj.sv)   25,920/25,920 = 100.0000%   control FIRED
  vs the OLD     oracle (cell6_inj.sv)       25,668/25,920 =  99.0278%   252 nodes differ
```

**The second line is the negative control and it is the point.** A 100% score against the forward
oracle alone would also be produced by a build that had silently kept the old wiring. It did not:
the old oracle now *fails*, on 252 nodes, so the chip is demonstrably running the new permutation.

# What changed on the chip

```
BEFORE (cell6_inj.sv)      orbits {30: 648,          180: 36}   684 orbits
NOW    (cell6_fwd_inj.sv)  orbits {30: 540, 90: 36,  180: 36}   612 orbits
```

**The 36 ninety-cycles are restored.** Those were the orbits carrying the "same local quaternion,
different plate" midpoint property, and they had never existed in hardware before this build.

# M09 is fully closed

The arc, for the record: a 25,920-node silicon dump found `cell6_4.sv` writing 72 nodes per cell
twice in one `always_comb` (M09) → the "half-wired and lossy" reading was **wrong**, the survivors
were a bijection (M13) → `gen_cell6.py` was written with a gate that **refuses to emit** unless
every plate is a bijection on 0..119 → that generator's output is now on silicon and matches its
own oracle 25,920/25,920. **The defect is not merely fixed, it is unexpressible by the tool that
produced it.**

# ⚑ AND IT CLOSED HOLD ON THE FIRST ROUTE — which supports the clock hypothesis

| build | writes/cell | attempts to close hold | WHS |
|---|---:|---|---:|
| `cell6_inj.sv` | 792 | 3 (`holdfix`, `holdfix3`) | +0.010 ns |
| `cell6_fwd_inj.sv` | 720 | **1** | **+0.010 ns** |

**Both land on exactly +0.010 ns.** The router pads to the same 10 ps minimum regardless of which
permutation it is routing — consistent with the hold limit being set by the **clock tree's skew**
(0.367 ns against a 0.212 ns datapath at Logic Levels 0), not by the permutation. Two independent
netlists, 5.00% of nodes different, different orbit censuses, identical hold margin.
⇒ This is evidence for the `arch/clock-familial` hypothesis, not proof of it. ⛔ No build of a
familialized clock exists.

# Artifacts

- `reports/v02/top_216inj_FWD_070427Z.bit` + `.ltx` — **both tracked, these reproduce it**
- `reports/v02/216inj_FWD_silicon_RUN9_FULL_070435Z.txt` — the 25,920-node dump
- `reports/v02/top_216inj_ab_fwd_util.rpt` · `top_216inj_ab_fwd_timing.rpt`
- generator `analysis/gen_cell6.py --module cell6_inj --name cell6_fwd_inj.sv`
- comparator `analysis/check_dump.py` (RTL oracle + planted positive control + smear detector)
- build `tcl/build216inj.tcl` with `CELLSRC` / `TAG` and the **restored hard timing gate**

⛔ Measured host drain **387.7 node-reads/s**. The fabric advances all 25,920 nodes in one 10 ns
cycle; the host reads one node in ~2.6 ms. That ratio is unchanged and remains the reason the
readout, not the arithmetic, is the problem.

# Honest ledger

- **Measured on silicon:** every number in the result block, at a register-verified clock, on a
  full dump, with a fired positive control and a fired negative control.
- **NOT MEASURED:** fmax of this build (only 99.999 MHz was run); injection on the forward cell;
  board power. The fwd build's fmax ladder has not been run.
- **Supersedes nothing.** M13/M14/M15 describe `cell6_inj.sv`, which is a different and still-valid
  permutation. Both are bijections; both ran; the censuses differ. Nothing is retracted.
