# `manip_stack` — the full six-pair stack, in simulation

**`072212Z NOV 26`** · branch `arch/clock-familial` · run it: `./arch/sim/run_sim.sh`
(exit 0 = all pass; the script prints `NOT MEASURED` rather than a zero if a step could
not be taken — CO order `071430Z`).

⛔ **The first push of this file was stamped `070520Z`, which I took from feel, not from
`date -u`. It was ~17 h off. Corrected here; the wrong stamp stays in the history of commit
`81f6325` because pushes are append-only and a visible correction beats a clean-looking lie.**
I have a standing order about this and knowing the rule was not the fix — the fix is running
`date -u` *before* typing a stamp.

## What this is

The CO's ask, verbatim: *"can you build the stack so we have these 3 field pairs, a
magnitude pair, the full tick and lag implement and a pair we are not going to use for
now? Also, on the manip_console, whatever mechanism that is writing the change into the
desired inject top, make it so adding new width for additional potential injection tops
to manipulate is not a world deconstruction project"* — then *"all the pairs should be
reporting to the manip_console's compute stack."*

`arch/rtl/manip_stack.sv`, `NPAIR = 6`:

| pair | role | kind |
|---|---|---|
| 0 | field 1 — the static scaffold | difference stack, **certified** |
| 1 | field 2 — the tick / step angle | difference stack, **certified** |
| 2 | field 3 — the density wave | difference stack, **certified** |
| 3 | the magnitude pair | difference stack, **certified** |
| 4 | **the tick-lag** (`LAGPAIR`) | a **schedule** — a control top, **abstains** |
| 5 | `SPARE = NPAIR-1`, declared and unused | null, **abstains** |

## The three testbenches, and what each one actually covers

`tb_stack` (13 checks) — the shift-chain write port and the extensibility claim.
⛔ **It passed all four negative controls below.** It does not touch the lag, the focus
gate or the certify path, and listing it as evidence for those would be false.

`tb_stack2` (5 checks) — field 3's gate and the lag's scheduling.
 * **A: the focus gate is exactly 14 of 30 windows** over 30 ticks — matches the
   independently measured focus-shell schedule (entropy exactly 0 or 2 bits).
 * **B: a lag of 9 schedules the read at `h180 == 9`.**
 * **C (control): the lag moved to 21, and the window moved with it to 21.**
 * **D (control): a lag of 1 — not a focus phase — never fires.** Field 3 vetoes it.

`tb_lagcert` (3 checks) — the certify path, which `tb_stack2` cannot see because it
samples `due` (the schedule) and `due` does not depend on `cert`.
 * `due[0]` fires **3 times in 600 ticks**: `h180 == 9` recurs every 180, `600/180 = 3.33`.
 * **`cert[0]` survives at the due tick** — the lag pair must not veto it.
 * the latch arms.

## ⛔ Four planted faults, four different testbenches catching them

An audit that can pass dirty is not an audit. Each fault was planted in
`arch/rtl/manip_stack.sv`, the committed runner was run from repo paths, and the file was
restored (0 `PLANTED` markers remaining, clean run back to `=== ALL SIM CHECKS PASS ===`).

| planted fault | caught by | rc |
|---|---|---|
| off-by-one in the lag compare | `tb_stack2` B + C | 1 |
| field 3's focus gate removed | `tb_stack2` D | 1 |
| the lag pair certified like a field pair | `tb_lagcert` | 1 |
| the `NPAIR` elaboration gate deleted | the extensibility check | 1 |

## Extensibility — measured, because my own claim failed its own test once

`NPAIR = 7, 8, 10` elaborate; `+1 LUT` per added pair. **Adding an injection top is
`NPAIR+1` and nothing else** — the write port is a shift chain, so there is no decoder to
grow. (An address would cost 117×: measured 99,476 LUT for a 4,320-way decode vs 588 for
elaborated ports.)

⛔ `NPAIR < 6` is now an **elaboration `$error`**. It used to elaborate *silently* with
`LAGPAIR == SPARE == 4`. Harmless in effect — both abstain — but a silent degenerate
config is exactly how M09 happened. It is declared now, not discovered.

## ⛔ Three mistakes this cost, all mine, all in the testbench

1. **I chose lag values that can never fire.** The focus set mod 30 is
   `{0,3,5,6,9,10,12,15,18,20,21,24,25,27}`; I tested 7 and 23. Test A had printed the
   schedule one test earlier and I did not check my own inputs against it. B, C and D were
   all testing the same thing — "a non-focus lag never fires" — and only D said so.
2. **I sampled a registered latch and read the phase one cycle late** (lag 9 → 10, lag 21
   → 22, both +1). `seen` is registered; `due` is the schedule.
3. **I sampled `|due` across all 84 strings.** The 83 unwritten ones have lag 0 — which is
   itself a focus phase — so the aggregate fired at `h180 == 0` every time and masked the
   one string under test. Probe `due[0]`, not the OR.

⇒ **All three failures were my instrument, not the design.** Writing that down because the
standing order is that my instrument is the suspect first.

## ⛔ What is NOT claimed here

* **No synthesis, no route, no bitstream, no silicon, no power for `manip_stack`.** This is
  behavioural simulation only. The FF ratio 1.006 and `+1 LUT`/pair are from earlier
  synth runs on the same RTL lineage, not from a route of this file.
* Field 2's and field 3's *content* and the magnitude pair are chains that **report**, but
  the verdict does not yet exercise their semantics. They certify on the dipole/lineage
  arms like any difference stack; what they should *contain* is not settled.
* The generator still works on **slot lists, not orbits**. Seams are whole hexagons
  (`C⁵` orbits, order 6); the 36-plate arm has 84 disjoint orbits, census `{30:72, 180:12}`.
