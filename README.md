# icosian-216-coresident

> ⚑⚑ **READ [M16](MILESTONES/M16-THE-INTENDED-PERMUTATION-IS-ON-SILICON-070440Z.md) FIRST —
> THE INTENDED PERMUTATION IS ON SILICON.** `cell6_fwd_inj.sv` routed, programmed and verified
> **25,920/25,920** at 99.999 MHz — and the OLD oracle now **fails** on 252 nodes, which is the
> negative control proving the chip runs the new wiring. **The 36 ninety-cycles are restored:**
> `{30:540, 90:36, 180:36}` instead of `{30:648, 180:36}`. It closed hold on the **first** route
> at the same `+0.010 ns` the old cell needed three attempts to reach — evidence the hold limit
> is clock-tree skew, not the permutation. **M09 is fully closed.**
>
> ⚑⚑ **THEN [M15](MILESTONES/M15-T5-INJECTION-VERIFIED-ON-SILICON-070450Z.md) FIRST — T5 IS
> CLOSED.** Injection verified on silicon with **both** controls: 25,920/25,920 against the
> injection oracle, and **25,919/25,920 against the no-injection oracle** — it fails there on
> exactly the one node predicted, so the injection is provably doing work. One plate, one of
> 120 local slots, one post-tick override; the value crossed from plate 0 to **plate 12** on the
> existing seams. ⛔ M15 also records a defect found in my own oracle (it was parsing
> `cell6_4.sv`, not the built `cell6_inj.sv`) and the proof that M13/M14 survive it.
>
> ⚑⚑ **THEN [M14](MILESTONES/M14-216-FULL-BENCHMARK-AND-HEADROOM-062230Z.md) AND
> [M13](MILESTONES/M13-THE-INJECTABLE-216-IS-ON-SILICON-070340Z.md) FIRST.** The injectable 216
> is on silicon and verified **25,920/25,920 against an RTL-parsed oracle**, and M14 is its full
> benchmark: **measured fmax 124.999 MHz** (1.84× the 68.07 MHz static bound), 2.913 W vectorless,
> and the finding that **92.9% of all logic in the design is address decode.**
>
> ⛔ **[M09](MILESTONES/M09-SILICON-FOUND-SEAM3-IS-HALF-DEAD-070250Z.md) said SEAM3 was
> "half-wired and lossy." THAT WAS WRONG and M13 corrects it** — the surviving writes are a
> **bijection**; nothing is lost. The silicon computes a *different* valid permutation
> (`{30:648, 180:36}` vs the intended `{30:540, 90:36, 180:36}`, no 90-cycles, 5.00% of nodes
> differ). M09 stays in the record as written, because it is how the defect was found.
> ⛔ Still true from M09: **every orbit/reach/equivariance result from `verify_216.py` describes
> the JSON model, not the silicon.** The oracle is `analysis/perm_from_rtl.py`.

The 216-plate icosian machine: four coresident seam levels, string quaternions carried by
pointer, golden arithmetic, **0 DSP everywhere** — plus the silicon benchmark suite measured on
an AMD Kria KV260 (`xck26-sfvc784-2LV-c`).

**Separate from** `icosian-lattice-computer` (the September 72-plate silicon build and the proven
hierarchical generator, which this does not replace) and `fib-icosian-architecture` (the
conventional-arithmetic reference decoders used here only as controls).

---

## CURRENT STATE — `v02`, as of `062230Z NOV 26`

### On silicon, measured tonight

| engine | result | verified against |
|---|---|---|
| `sieve_recur` | window 8,640 → **1,664** survivors, `chk=0x086f` | **bit-exact to the September oracle**, and to closed-form wheel density (1.0041) |
| `sieve_recur_prog` | **four decades** of window, 8,642 → 3,000,002, one bitstream | wheel density at 1.004 / 1.001 / 1.000 / 1.000 · `ticks = window/30` exactly |
| `sieve72` | window 8,640 → **2,307** survivors (2,3,5 filter only) | closed-form 2,304 → 1.0013 |
| **`ring216_inj` FORWARD CELL** | **the INTENDED permutation, on silicon**: 25,920/25,920 at 99.999 MHz, orbits `{30:540, 90:36, 180:36}` | `perm_from_rtl.py` on `cell6_fwd_inj.sv`, with the OLD oracle as a **fired negative control** (252 nodes differ) |
| **`ring216_inj` + INJECTION** | **T5 CLOSED:** 25,920/25,920 with a one-node override on tick 1; the no-injection oracle fails on exactly the predicted node. Value moved plate 0 → **plate 12** on existing seams | `perm_from_rtl.py`, **positive AND negative** control, smear count 2/2, 180-cycle site |
| **`ring216_inj`** | **25,920/25,920 nodes** at 9 commanded ticks, **full-dump clean to 124.999 MHz** (fails 5 nodes at 142.9, all bit 5, blocks 4–5) | an **RTL-parsed** oracle, `analysis/perm_from_rtl.py`, with a planted positive control |
| `scan15` | 120/120 antipodes, order 1023/1023, **fmax ∈ (71.4, 76) MHz** — 18 points, monotonic. 213 MHz is bimodal (M07 §8) | reference rebuilt from `machine_init.hex`; `−V[i]==V[119−i]` for 120/120 |

### On the board

| build | state |
|---|---|
| `ring216_4` → `top_216ab.bit` | **routed, bitstream, gates pass** — 50,538 LUT / 183,253 FF / 0 DSP / 309.2 MHz. **No injection: this is the CONTROL arm.** |
| `ring216_inj` → `top_216inj_holdfix3.bit` | ⚑ **ON SILICON AND VERIFIED.** All constraints met: WNS +5.308, WHS +0.010, 0 failing endpoints either way. FF 1.0172, SRL 0, DSP 0, 70,708 LUT. **25,920/25,920 against an RTL-parsed oracle at exactly 9 commanded ticks.** See M13. |

### Read these first

1. **[`THE_216_MACHINE_AND_ITS_BENCHMARKS.md`](THE_216_MACHINE_AND_ITS_BENCHMARKS.md)** — the full
   document, Parts 1–9. Every figure tagged MEASURED / MODEL / NOT MEASURED.
2. **[`MILESTONES/M04-SILICON-BENCHMARK-SUITE-061935Z.md`](MILESTONES/M04-SILICON-BENCHMARK-SUITE-061935Z.md)**
   — the silicon suite, with its NOT-MEASURED section.
3. **[`H30_HANDOFF_ANSWERS.md`](H30_HANDOFF_ANSWERS.md)** — the eight external checks, answered.

---

## PROVENANCE — nothing here is deleted

CO order `061505Z`: *"Make sure our pushes aren't deleting old submissions, but rather we are
creating a provenance with the most current being the most current and all the historical progress
still readable, even if it wasn't perfect."*

- `MILESTONES/Mnn-*.md` — **append-only.** A milestone is never edited once its successor exists,
  except to add a pointer forward. Superseded READMEs are kept as `README-vNN-SUPERSEDED-*.md`.
- `reports/vNN/` — per-version, **never overwritten.** Includes failed runs on purpose:
  `*.PRUNED.*` and `216inj_100MHz_ATTEMPT1_FAILED_*` are the negative examples that give the
  gates meaning. **A gate nobody has seen fail is a ritual.**
- **No force-push, no rebase, no amend-after-push.** The git history *is* the provenance.

### Milestone log

| # | DTG | milestone | reports |
|---|---|---|---|
| M17 | `071510Z NOV 26` | ⚑ [**THE WELD IS A SCHEDULE, NOT A COMBINER**](MILESTONES/M17-THE-WELD-IS-A-SCHEDULE-NOT-A-COMBINER-071510Z.md) — the F/I weld's `valid=NO` answers the wrong question: his search was for a **constant group multiply**, but the tick is **two-sided** (`g5·q·g6`) so no single `g` can express it. The pairing is a **constant LAG of 28**, and the weld closes whenever **`t+s ≡ 0 mod 30`** — verified 6/6 on **both** Q8 and SERV. `A∪B` is not tick-closed, so a weld defined as a fixed node SET cannot close; the lag never asks it to. | — |
| M16 | `070440Z NOV 26` | ⚑ [**THE INTENDED PERMUTATION IS ON SILICON**](MILESTONES/M16-THE-INTENDED-PERMUTATION-IS-ON-SILICON-070440Z.md) — `cell6_fwd_inj.sv`, 25,920/25,920 vs its own oracle AND **25,668/25,920 vs the old one (252 nodes differ)**. Orbits `{30:540, 90:36, 180:36}` — **the 36 ninety-cycles restored**. All gates pass, WNS +4.469, WHS +0.010, **hold closed on the FIRST route**. M09 fully closed. | `reports/v02/` |
| M15 | `070450Z NOV 26` | ⚑ [**T5 INJECTION VERIFIED ON SILICON**](MILESTONES/M15-T5-INJECTION-VERIFIED-ON-SILICON-070450Z.md) — 25,920/25,920 vs the injection oracle **and 25,919/25,920 vs the NO-injection oracle**, differing on exactly the predicted node `F⁸(2)` = plate 12 slot 98. Single-tick override confirmed by smear count; 180-cycle site. ⛔ Records an oracle defect (parsed `cell6_4.sv`, build uses `cell6_inj.sv`) and proves the permutations identical, so M13/M14 stand. | `reports/v02/` |
| M14 | `062230Z NOV 26` | ⚑ [**FULL 216 BENCHMARK + TOPS HEADROOM**](MILESTONES/M14-216-FULL-BENCHMARK-AND-HEADROOM-062230Z.md) — measured fmax **124.999 MHz** at 25,920/25,920 (1.84× the static bound); 2.913 W vectorless; **92.9% of all logic is address decode**, an injectable cell costs **357×** a plain one; headroom is **FF-bound ~1.45×**. ⛔ Retracts a 142.9 MHz claim made from a 6.67% subsample. | `reports/v02/` |
| M01 | `061249Z NOV 26` | A+B coresident 216 routed, bitstream, **no injection** — the control arm | `reports/v01/` |
| M02 | `061505Z NOV 26` | [work order: chip handover](MILESTONES/M02-WORK-ORDER-061505Z.md) — T1–T7 | — |
| M03 | `061905Z NOV 26` | [first silicon results](MILESTONES/M03-FIRST-SILICON-PRIME-BENCHMARK-061905Z.md) — prime pre-filter, four decades | `reports/v02/` |
| M04 | `061935Z NOV 26` | [silicon benchmark suite](MILESTONES/M04-SILICON-BENCHMARK-SUITE-061935Z.md) — three engines, measured fmax | `reports/v02/` |
| M13 | `070340Z NOV 26` | ⚑ [**THE INJECTABLE 216 IS ON SILICON**](MILESTONES/M13-THE-INJECTABLE-216-IS-ON-SILICON-070340Z.md) — 25,920/25,920 vs an RTL-parsed oracle at exactly 9 commanded ticks. All gates pass. **Corrects M09: it is a bijection, not lossy.** | `reports/v02/` |
| M12 | `070320Z NOV 26` | [the COLLISION is the COMPUTE](MILESTONES/M12-THE-COLLISION-IS-THE-COMPUTE-070320Z.md) — fringe period 15, every value an icosahedral angle, `C` is an isometry so nothing is lost. **M09's site was right, the combiner was wrong.** Needs both arms. | — |
| M11 | `070315Z NOV 26` | [conjugate seams: chirality is PAIRED](MILESTONES/M11-CONJUGATE-SEAMS-AND-THE-TERNARY-STRUCTURE-070315Z.md) — conjugation exchanges left/right exactly; 12 slots = 4 fibers of 3; `K(SEAM4)` is the free mirror seam. SEAM3 needs no re-siting. | — |
| M10 | `070300Z NOV 26` | [the MIRROR tick generates the full two-sided group](MILESTONES/M10-THE-MIRROR-TICK-GENERATES-THE-FULL-GROUP-070300Z.md) — conjugation ≠ negation; `|<C,MIRROR>| = 7,200`, reach 30/120 → **120/120**. September's 108+108 is the fitting build. | — |
| M09 | `070250Z NOV 26` | ⛔ [**SILICON FOUND SEAM3's IMPORT IS DEAD** on 6 of 12 slots](MILESTONES/M09-SILICON-FOUND-SEAM3-IS-HALF-DEAD-070250Z.md) — organization A is half-wired. Qualifies the coresidency claim. No gate could see it. | `reports/v02/` |
| M08 | `070130Z NOV 26` | [the 216 routes; the free tick pays in HOLD](MILESTONES/M08-THE-FREE-TICK-PAYS-IN-HOLD-070130Z.md) — setup MET +0.308, hold short 56 ps on 116/367k. `Logic Levels: 0` is why. **Not programmed.** | `reports/v02/` |
| M07 | `062000Z NOV 26` | [213 MHz is BIMODAL, not a band](MILESTONES/M07-OPERABLE-BANDS-NOT-AN-FMAX-062000Z.md) — §8 corrects this file's own headline: 1 clean / 2 runaway at the same clock. **M04's fmax STANDS.** | `reports/v02/` |
| M06 | `061950Z NOV 26` | [how the 100 MHz numbers go wrong](MILESTONES/M06-HOW-THE-NUMBERS-GO-WRONG-061950Z.md) — the normalize cascade fired ZERO times; `s = 1+2×15 = 31` exactly. The radius ran away, not the geometry | `reports/v02/` |
| M05 | `061945Z NOV 26` | [what the 100 MHz values are](MILESTONES/M05-WHAT-THE-100MHZ-VALUES-ARE-061945Z.md) — deterministic, outside the algebra; readout hypothesis rejected by experiment | `reports/v02/` |

---

## THE THINGS THAT WILL BITE THE NEXT PERSON

Each of these cost real time tonight and is recorded so it costs nothing next time.

- ⛔⛔ **A SUBSAMPLE CANNOT BOUND fmax.** A `STRIDE=15` ladder (1,728 of 25,920 nodes, 6.67%)
  reported **1728/1728 PASS at 142.856 MHz**; the full dump at the same clock failed **5** nodes,
  at slots **8, 51, 65** — every one of which that stride skips. The clean result was reported
  and had to be retracted. Use `tcl/full_ladder.sh`; keep `tcl/fmax_ladder.sh` for shape only.
- ⛔⛔ **AN INSTRUMENT FAILURE IS NOT A DEVICE FAILURE.** The PL PLL can only hit
  `5 10 20 25 33 40 50 52 55 58 62 66 71 76 83 90 100 111 125 142 166 200 250` MHz. Asking for
  68/75/85 makes `setpl.tcl` **error out**, leaving the fabric at bringup's **5 MHz — below TCK**,
  so the debug hub dies and the dump is garbage. The first ladder recorded three *device*
  failures that were really an unset clock. Both ladders now **hard-gate on clock readback**.
- ⛔ **`set -u` kills any script that sources Xilinx `settings64.sh`** — Vitis's own
  `.settings64-Vitis.sh` references an unbound `PYTHONPATH`. The first ladder ran **zero points**
  and said so only on stderr. This is exactly why stderr is never suppressed here.
- ⛔ **The stderr guard matches the forbidden redirect in COMMENTS AND IN PROSE too.** Writing a
  note that spells the suppression idiom out — even inside a heredoc, even in this list — blocks
  the whole tool call. Write “no stderr suppression” instead of the operator. Measured twice.

- ⛔ **The PL clock constraint is TWO-SIDED.** Upper bound is the design's fmax. **Lower bound is
  JTAG TCK — below it the debug hub dies, and the debug hub is the only readout.** A 5 MHz fabric
  with the default 15 MHz TCK loses the ILA/VIO entirely, and nothing about the failure looks like
  a clock problem.
- ⛔ **`bringup.tcl` hardcodes PL0 back to 5 MHz.** Order is **bringup first, then `setpl.tcl`.**
- ⛔ **The PL clock is per-bitstream.** `sieve_recur` fmax is ~38 MHz; programming it at the
  100 MHz the 216 wants produces plausible-looking wrong numbers.
- ⛔ **A `.bit` carries no statement of its own timing requirement.** The operating point lives in
  the repo, never in the silicon. There is no readback that says "this design wants ≤38 MHz."
- ⛔ **Cardinality is not correctness.** At 100 MHz `scan15` is broken and still emits exactly 120
  distinct values, 119 out-of-set. Check set *membership* and stream *order*.
- ⛔ **"Out-of-set" is a symptom, not a diagnosis.** Before calling silicon broken, run all four:
  is it **deterministic** (periodicity ⇒ not metastability), does it **preserve the golden norm**
  (⇒ still in the algebra), is it **closed under the group ops** (⇒ a sheet/phase/scale), and
  **run fast / read slow** (⇒ compute fault vs readout fault). See M05.
- ⛔ **`write_bitstream` is not gated on slack.** Vivado will hand you a timing-violating bitstream
  with every resource gate passing clean. `tcl/build216inj.tcl` now hard-errors on WNS/WHS < 0 —
  and on `070130Z` that gate is what stopped a 116-hold-violation bitstream reaching the board.
- ⛔ **A hold violation cannot be fixed by slowing the clock.** Setup slack scales with the
  period; hold does not. A hold failure is wrong at every frequency. Opposite of the `scan15`
  100 MHz case, where slowing down WAS the fix.
- ⚑ **The 0-LUT tick creates hold pressure by construction.** `sq_reg → sq_reg` with
  `Logic Levels: 0` gives 212 ps of data delay against 165 ps of clock skew at fanout 184,117.
  The property that makes the permutation free is the property that removes hold margin, and it
  only shows up at large plate counts. See M08.
- ⛔ **A VIO commit is milliseconds — millions of cycles.** Nothing the host asserts can last one
  cycle. Sequencing lives in fabric (`run_go` edge → exactly `run_n` ticks, override on tick 1),
  and `ticks_done` is read back so the count is **measured, not assumed.**
- ⛔ **`pgrep -f` matches your own watcher.** Use `-x`.
- ⛔ **Generated source through more than one escaping layer**: `wire \[2:0] sel_blk` becomes an
  escaped identifier named `[2:0]` and every 3/7-bit control silently becomes **1 bit wide** —
  with all four resource gates still passing. Wrappers live on disk as real files.
- ⛔ `PRIMITIVE_GROUP==FLOP_LATCH` does not exist in Vivado 2026.1 — it is `REGISTER`, and a wrong
  value returns `{}` with **no error**. The FF census hard-errors on 0.
- ⛔ `systemctl --user is-active graphical-session.target` reads **inactive on a healthy desktop**
  under lightdm+Cinnamon. Never a liveness test; `deskcheck.sh` probes X with a `:99` control.
