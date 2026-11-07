# M08 — THE 216 ROUTES, SETUP IS MET, AND THE FREE TICK PAYS FOR ITSELF IN HOLD

**Stamped `070130Z NOV 26`** · `ring216_inj` @ PLFREQ=71 (14.08 ns) · attempt 3
Reports: `reports/v02/` · ⛔ **BITSTREAM WRITTEN BUT NOT PROGRAMMED — IT FAILED THE HOLD GATE.**

## The result

```
WNS  +0.308   TNS  0.000      0 failing of 367,180 endpoints    SETUP MET
WHS  -0.056   THS -1.606    116 failing of 367,164 endpoints    HOLD FAILED
"Timing constraints are not met."

GATE_FF_COUNT   184,555  vs 181,440 required -> ratio 1.0172    PASS, nothing pruned
GATE_SRL_COUNT  0                                                PASS
GATE_DSP_COUNT  0                                                PASS
```

⇒ **Three of four gates pass. The fourth is hold, and hold is the one that cannot be waved
through.** 116 endpoints of 367,164 is 0.032%, worst case 56 ps.

⚑ **THE GATE I ADDED AT `061920Z` IS WHAT CAUGHT THIS.** `write_bitstream` is **not** gated on
slack in Vivado — the `.bit` was written, 7,797,901 B, with every resource gate clean. Without
`if {$whs < 0} { error ... }` in the script I would have programmed a bitstream with 116
hold-violating endpoints and then spent the night debugging silicon that was never going to work.

## ⛔⛔ WHY IT IS HOLD, AND WHY THAT IS THE ARCHITECTURE SPEAKING

The failing engine paths are `sq_reg[X]/C → sq_reg[Y]/D` — state register to state register:

```
Data Path Delay:  0.212 ns   (logic 0.112, route 0.100)
Logic Levels:     0                     <-- a bare Q-to-D wire
Clock Path Skew:  0.165 ns
clock net fanout: 184,117
```

**`Logic Levels: 0`.** The tick is a *permutation*, so by construction there is nothing between
the registers. That is precisely the property every prior milestone celebrated — *"a seam costs
ZERO LUT, the tick is WIRES, 32 LUT at any plate count, group closure is a LAW."*

⇒⇒ **AND IT IS THE SAME PROPERTY THAT FAILS HOLD.** With zero logic there is only 212 ps of data
delay to cover 165 ps of clock skew across a net fanning out to 184,117 loads. **The free tick
buys its freedom in hold pressure.** It is invisible at small plate counts because the clock
fanout — and therefore the skew — is small; it only appears at this scale.

⚑ The two violator classes split cleanly on logic depth, which is the confirmation:
| class | path | logic levels | worst slack |
|---|---|---|---|
| readout address | `u_vio/inst/... → u_eng/.../rdp[N].r_reg[6]/D` | LUT6 = 1–2 | **−0.056 ns** |
| **the tick** | `u_eng/.../sq_reg[X]/C → sq_reg[Y]/D` | **0** | −0.032 ns |

## ⛔ SLOWING THE CLOCK DOES NOT FIX THIS

Setup slack scales with the clock period; **hold slack does not.** A hold violation is wrong at
25 MHz exactly as it is at 71 MHz. This is categorically different from the `scan15` 100 MHz
failure, where dropping the clock *was* the remedy. ⇒ **Do not "fix" a hold failure by running
slower. It will produce a design that looks like it works and captures wrong data.**

## The remedy being applied

Vivado already attempted the correct fix during routing — `Phase 5.4.1.2 Lut RouteThru Assignment
for hold`, inserting LUT delay into the too-fast paths — and took THS from **−12.083 → −1.606**.
It ran out of effort with 116 endpoints left.

`tcl/../holdfix.tcl` resumes from `top_216inj_routed.dcp` (no re-place, no re-route from scratch):
1. over-constrain with `set_clock_uncertainty -hold 0.100` — ask for 100 ps where the deficit is
   56 ps, so the route-thru insertion overshoots;
2. `route_design -preserve`;
3. **drop the artificial uncertainty and report the TRUE slack** — the gate must pass on real
   numbers, not on the over-constraint;
4. hard-error if WNS or WHS is still negative; write the bitstream only if both pass.

LUT headroom is the right currency to spend here: route-thrus cost LUTs and the design is at
59.9%.

## Route history for this build, all three attempts kept

| attempt | constraint | outcome |
|---|---|---|
| 1 | 100 MHz / 10.00 ns | **did not converge** — 7 global iterations, 4 h 20 m, WNS frozen at −0.553, overlaps rising. Log in `reports/v02/216inj_100MHz_ATTEMPT1_FAILED_*` |
| 2 | 83 MHz / 12.05 ns | abandoned in synth — 83 MHz is a **measured-failing** clock on this part |
| 3 | 71 MHz / 14.08 ns | **routed.** Setup met (+0.308). Hold short by 56 ps on 116 of 367 k endpoints. Hold fix in progress |

⚠ Attempt 3's route took ~3 h 40 m: 216,962 overlaps → 0 across three global iterations, then
`Phase 7 Hold Fix`. My first ETA of 25–50 min was wrong because I read "iteration 1 reached zero
overlaps" as "routing done" — Phase 5 runs several iterations, and clearing the last overlaps cost
setup margin (+6.602 → +0.307), which is why it re-ripped.


---

## ⛔ ADDENDUM `070200Z` — THE FIRST HOLD FIX WAS A NO-OP, AND WHY

`holdfix.tcl` set `set_clock_uncertainty -hold 0.100` and ran `route_design -preserve`.
Measured, all three checkpoints from that run:

```
TIMING BEFORE                 WNS 0.308  WHS -0.056  hold-violating-paths  116
TIMING AFTER_PRESERVE_ROUTE   WNS 0.308  WHS -0.156  hold-violating-paths 2000   (under the
                                                      artificial 100 ps constraint)
TIMING FINAL_TRUE             WNS 0.308  WHS -0.056  hold-violating-paths  116   (unchanged)
```

⇒ **`-preserve` preserves the existing routing — which is exactly what has to CHANGE to insert
delay into a too-fast path.** It ran 168 s and moved nothing. Wrong flag for the job, and the
over-constraint had no vehicle to act through.

⚑ **AND THERE IS A PURPOSE-BUILT TOOL I DID NOT KNOW ABOUT.** From `help -long phys_opt_design`:

```
-directive ExploreWithHoldFix            multiple optimization passes, with hold fixing
-directive ExploreWithAggressiveHoldFix  same, more aggressive
```

That is this exact problem, and I found it by **reading the tool's own help** rather than
inventing a remedy. `holdfix2.tcl` now runs `ExploreWithAggressiveHoldFix` on the routed
checkpoint, then `route_design` **without** `-preserve` to legalize what it changed, then gates on
the true slack.

⇒ **THE LESSON, which is the same one as the September repo:** before building a workaround, check
whether the tool already names the problem. I wrote an over-constrain-and-reroute scheme when a
directive existed for it. Two of tonight's real wins — the TCK-below-fabric-clock rule and the
`sieve_recur` oracle — came from reading his documentation instead of re-deriving; this one came
from reading Xilinx's.
