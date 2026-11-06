# WORK ORDER — `061505Z NOV 26` · CO asleep, chip in my hands

**His words:** *"Once you get it onto the fabric, I want a full prime benchmark suite done with
all the reports pushed to repo... For each milestone, I want a write up from you in .md format on
my desktop and pushed as a readme with each version we commit to the repo."* Board stays plugged
in. Sudo available. *"Stay focused, don't stall."*

## THE BUILD — do not lose sight of it

`ring216_inj`: the A+B coresident 216 **with injection**, 6 injectable cells on the diagonal
(block b → its cell b). Bitstream `top_216inj.bit`. OOC measured 70,115 LUT (59.87%) /
183,253 FF (78.23%) / 0 DSP / 0 BRAM / 0 CARRY8 / 0 SRL / FF gate 1.0100.

⛔ `top_216ab.bit` exists and is correct but has **NO INJECTION** — it is the CONTROL arm.
⛔ Injection is **one-hot constant-index, post-tick**: `ov = ns; if (hit) ov[node] = inj_val`.
Measured +3,257 LUT/cell vs +10,351 for a variable part-select. Do not "improve" it to an
addressed write — 36 injectable cells is 143% of the part.

## TASKS — in order. Mark DONE with a DTG from `date -u`, never from feel.

- [ ] **T1 — GATES.** `build216inj.tcl` finishes. FF vs 181,440 (ratio ≥ 1.0, or it PRUNED),
      SRL == 0, DSP == 0, WNS > 0, hold closed (WHS ≥ 0, THS == 0).
      ⛔ If a gate fails, STOP and fix. Do not program a build that failed a gate.
- [ ] **T2 — PROGRAM THE FABRIC.** Exact order, from HIS bring-up notes in `silicon/RESULTS.md`:
      1. `xsdb silicon/scripts/bringup.tcl` — **PS-PL isolation is the wall.** His words: *"a
         stock boot that loads no PL leaves the PS-PL isolation up, so a JTAG-loaded fabric gets
         NO CLOCK — 'clock enabled in a register' ≠ 'clock in the fabric.'"*
      2. `PLMHZ=100 xsdb tcl/setpl.tcl` — **DONE `061515Z`, verified: PL0 = `0x01010A00`,
         99.999 MHz, margin 6.7× over TCK.**
         ⛔⛔ **WHY THIS IS NOT OPTIONAL:** his note says *"keep JTAG TCK below the fabric clock
         for the debug hub."* `bringup.tcl` leaves PL0 at **5.000 MHz** and Vivado's default TCK
         is **15 MHz** — TCK above the fabric clock **breaks the debug hub, which is how the VIO
         is driven**, and nothing about the failure looks like a clock problem. The build closes
         at the 100 MHz constraint (WNS +3.016), so raise the clock rather than crawl the JTAG.
      3. `HWMODE=probes BIT=… xsdb/vivado tcl/hw_console.tcl` — discover probe names.
         ⛔ Never guess Vivado's generated probe names. Expect `INJECTION_CAPABLE 1`; if it
         prints 0 you are pointed at `top_216ab.bit`, the no-injection control.
      ⚠ If hw_server cannot see the cable: his note says unbind FT4232H **interface 0** from the
      kernel `ftdi_sio` driver and grant libusb access. (Not needed so far — the chain enumerated
      with `ftdi_sio` bound and `/dev/ttyUSB0-3` present.)
      ⚠ Assert the REGISTER readback, not the derived MHz: `PS_REF_CLK` is 33.3333… so 100 MHz
      computes as 99.999, and a 0.001 tolerance failed on a perfectly-set clock.
- [ ] **T3 — SEED + ADDRESSING**, `enable=0`. `analysis/check_silicon.py` splits slots 0–1
      (plate-DISCRIMINATING) from 2–119 (plate-constant, identical on every plate).
      ⛔ A pass on the undiscriminating population alone is NOT a pass — a fault was measured
      passing 354/354 there.
- [ ] **T4 — TICK.** T is uncontrolled over VIO (a commit is ms; 5 MHz is thousands of cycles),
      so the state must equal `P^j`(seed) for exactly ONE j of 180. ⚠ The baked seed cannot
      separate j from j+90: `P^90` moves only the 6,480 nodes on 180-cycles, all at
      plate-constant slots, and fixes all 432 slot-0/1 nodes.
- [ ] **T5 — INJECTION ON SILICON.** inject → tick → recover. First thing the machine does that
      is not pure transport.
      ⇒ **CANONICAL SITE, DETERMINED `061511Z`: `IJBLK=0 IJPLATE=0 IJSLOT=2 IJVAL=99`.**
      ⇒ **USE A 180-CYCLE SITE OR THE TEST IS DEGENERATE.** Injection breaks the T4 j/j+90 tie
      ONLY if the injected node is on a 180-cycle — `P^90` fixes every 30- and 90-cycle node, so
      injecting there leaves the tie intact. Verified both ways on synthetic dumps: slot 5
      (30-cycle) → `DEGENERATE {11,101}`; slot 2 (180-cycle) → **`PASS, unique among 180`**.
      ⇒ 1,080 of the 4,320 injectable sites are on 180-cycles, evenly 180 per block.
      ⇒ Slot 2's orbit **visits 36 distinct plates** in its 180 ticks, so one 7-bit write
      demonstrates transport across 36 plates through the seams.
      ⇒ **VALUE 99.** ⛔ There is NO free sentinel — all 128 codes appear in the baked seed. But
      99, 102 and 119 each appear exactly ONCE (99 natively at gp=99 slot=0, which is NOT an
      injectable site, so no collision). Occurrence count must go 1 → 2; that is the smoke test.
      The rigorous test is the full predicted-state match in `check_silicon.py --inject GP SLOT VAL`.
- [ ] **T6 — FULL PRIME BENCHMARK SUITE on the chip.** Both arms, with controls, including a
      NEGATIVE control that must fire. ⛔ The published 0 FN / 0 FP is **BPSW's, not the fold's**
      — the fold is one-sided: FN=0 always (identity), FP=25 at 2e5 (Fibonacci pseudoprimes).
      Quote the fold's own numbers as measured here, and say which arm produced each figure.
      ⛔ Energy/throughput: say NOT MEASURED unless measured. The PL runs at 5 MHz.
- [ ] **T7 — REPORTS AND PUSH.** `reports/vNN/` (never overwrite), `MILESTONES/Mnn-*.md`
      (append-only), `README.md` = current state + a log linking every prior milestone, plus a
      `.md` write-up on his Desktop. ⛔ No force-push, no rebase, no amend-after-push.

## STANDING TRAPS THAT HAVE ALREADY BITTEN THIS WATCH

- `pgrep -f` matches my own watcher → I reported a false *"3 vivado procs"*. Use `-x`.
- Generated source through more than one escaping layer: `wire \[2:0] sel_blk` became a **1-BIT
  WIRE** (escaped identifier named "[2:0]") and **all four gates would have passed** while the
  readout could only reach block 0, slot 0–1. Wrappers live on disk as real files now.
- `PRIMITIVE_GROUP==FLOP_LATCH` does not exist in Vivado 2026.1 — it is `REGISTER`, and a wrong
  value returns `{}` with **no error**. The census hard-errors on 0 now.
- `systemctl --user is-active graphical-session.target` reads **inactive on a healthy desktop**
  under lightdm+Cinnamon. Never a liveness test. `deskcheck.sh` probes X with a `:99` control.
- Price the WRITE STYLE before the port. `040310Z`: I was 18× off in *which question mattered*.
- The 7-bit label is an **EXACT** encoding of a native icosian; coordinates are recoverable from
  the shared 120-entry table. Injecting a label **is** a quaternion change. The table is NOT
  instantiated on-chip — recovery is host-side, and that is correct.
