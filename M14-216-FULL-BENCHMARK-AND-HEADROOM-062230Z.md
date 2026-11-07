% IAM / ring216_inj — full benchmark (A+B coresident 216 with injection, 25,920 nodes)
% utilization · timing · power · throughput · fmax ON SILICON · TOPS headroom
% `062230Z NOV 26` · KromeMint/icosian-216-coresident · M14
% Template: the CO's own `silicon/BENCHMARK_SIEVE72.md` (160300Z SEP 26), same seven sections.

# What this measures

`top_216inj_holdfix3.bit` on **KV260 `xck26-sfvc784-2LV-c`**. 216 plates × 120 nodes = **25,920
nodes**, 7 bits each — a pointer into the 120 vertices of 2I, not a coordinate. One tick is
`C(q) = g₅·q·g₆` applied to every node simultaneously. Both A and B organizations coresident.
6 injectable cells on the block diagonal.

**Every state verdict in this document comes from `analysis/check_dump.py`, which compares the
silicon against a permutation parsed out of the RTL by `analysis/perm_from_rtl.py` — not from
`seams4_h6.json`.** M09 cost a bitstream to learn that a model not parsed from the artifact
under test is a second opinion, not an oracle. The comparator **plants a positive control** (it
corrupts one node and requires the score to drop) and refuses to print a pass if the control
did not fire. Every result below is accompanied by its fired control.

# Utilization (measured, ROUTED)

| resource | used | available | % | note |
|----------|-----:|----------:|---:|------|
| CLB LUT (sites) | 70,708 | 117,120 | 60.37 | 86,036 LUT *primitives* — see the split below |
| CLB Registers | 184,555 | 234,240 | **78.79** | **the binding constraint** |
| LUT as Memory | 20 | 57,600 | 0.03 | route-thru from the hold fix, not DistRAM by design |
| F7 Muxes | 21,168 | 58,560 | 36.15 | 100% readout |
| F8 Muxes | 10,584 | 29,280 | 36.15 | 100% readout |
| CARRY8 | 9 | 14,640 | 0.06 | route-thru from the hold fix |
| **DSP** | **0** | 1,248 | **0.00** | zero by derivation: group closure never multiplies |
| **Block RAM** | **0** | 144 | **0.00** | 5.18 Mbit idle |
| **URAM** | **0** | 64 | **0.00** | 18.43 Mbit idle |
| SRL | 0 | — | — | SRL breaks coresidency (CO: "we never used SRL") |

⚑ **181,440 of the 184,555 FF are state** (25,920 nodes × 7 bits). The entire machine carries
only **3,115 FF of overhead**. It is 98.3% storage.

## ⛔⛔ WHERE THE LOGIC ACTUALLY GOES — 92.9% IS ADDRESS DECODE

Measured by counting LUT primitives by hierarchical name out of the routed checkpoint
(`get_cells -hier`), not inferred:

| | LUT | share |
|---|---:|---:|
| readout address decode (`rdp[*]`, the `rd_slot==kk` scan) | 49,930 | 58.0% |
| injection address decode (`g_inj`, the 6 diagonal cells) | 30,010 | 34.9% |
| debug hub + VIO | 768 | 0.9% |
| **tick, seams, sequencer, all glue** | **5,328** | **6.2%** |
| | 86,036 | 100.0% |

Per-cell, measured: a **non-injectable** cell6 costs **14 LUT** (median of 30). An **injectable**
one costs **5,001** (mean of 6: 4,536 / 4,536 / 5,797 / 5,811 / 4,536 / 4,794).

⇒ **The cost of making one cell injectable is 357×.** The standing finding — *"INJECT RIDES A
PORT, NOT AN ADDRESS — an address costs 117×"* — is confirmed and the multiplier is worse than
recorded. Both of the two large consumers in this design do the same forbidden thing: map a
**name** to a **place**. The tick itself, all 25,920 nodes and all four seams, is wires.

# Timing

| | value |
|---|---|
| constraint | 50 MHz (20 ns) |
| WNS | **+5.308 ns**, 0 failing of 367,180 |
| WHS | **+0.010 ns**, 0 failing of 367,164 |
| static-analysis fmax | 1/(20 − 5.308) = **68.07 MHz** |
| **measured fmax, full 25,920-node verification** | **124.999 MHz = 1.84× the static bound** |

# fmax ON SILICON (measured)

Each point **reprograms**: the seed lives in FF INIT, so changing the clock destroys state and
only a bitstream reload restores it. Clock verified by **register readback**, not by the
requested value.

## Full 25,920-node dumps — the only points that bound fmax

| actual MHz | matched | % | bad | drain (reads/s) | verdict |
|-----------:|--------:|---:|----:|----------------:|---------|
| 99.999 | 25,920/25,920 | 100.000 | 0 | 349.7 | **PASS** |
| 111.110 | 25,920/25,920 | 100.000 | 0 | 344.5 | **PASS** |
| **124.999** | **25,920/25,920** | **100.000** | **0** | 326.8 | **PASS — ceiling** |
| 142.856 | 25,915/25,920 | 99.981 | **5** | 343.8 | FAIL |

Control fired on every row. ⇒ **Measured ceiling ≥ 124.999 MHz; bracket (125.0, 142.9).**

## ⛔ A SUBSAMPLE CANNOT BOUND fmax — THIS IS THE METHOD ERROR THIS BUILD CAUGHT

A `STRIDE=15` ladder (1,728 of 25,920 nodes, 6.67%) reported **1728/1728 PASS at 142.856 MHz**.
The full dump at the same frequency failed **5** nodes — at slots **8, 51, 65**, every one of
which STRIDE=15 skips (it samples 0,15,30,…,105). **The strided result was reported as clean
and had to be retracted.** My search's edge is not the thing's edge.

The strided ladder is kept for its *shape* only, and labelled: `216inj_FMAX_LADDER_COMBINED_062210Z.csv`
(PASS 66 · 71 · 76 · 83 · 90 · 100 · 111 · 125 · 142.9; FAIL 166.7 · 200.0; no readout at 250.0).
⛔ **68 / 75 / 85 MHz are NOT PLL-achievable** (the set is 5 10 20 25 33 40 50 52 55 58 62 66 71
76 83 90 100 111 125 142 166 200 250). `setpl.tcl` errors on them; the first ladder recorded
them as device failures when the fabric had actually been left at bringup's 5 MHz — **below TCK,
so the debug hub died.** An instrument failure is not a device failure. They are NOT MEASURED.

## The 142.856 MHz failure is one bit lane in two blocks

| plate | blk | cell | p | slot | got | want | XOR |
|------:|----:|-----:|--:|-----:|----:|-----:|----:|
| 144 | 4 | 0 | 0 | 8 | 63 | 31 | 32 |
| 152 | 4 | 1 | 2 | 51 | 92 | 124 | 32 |
| 152 | 4 | 1 | 2 | 65 | 61 | 29 | 32 |
| 180 | 5 | 0 | 0 | 51 | 92 | 124 | 32 |
| 180 | 5 | 0 | 0 | 65 | 61 | 29 | 32 |

**All five XOR to 32 — bit 5 only — in both directions, confined to blocks 4 and 5 of 6.** One
path family, not general breakdown. This is a placement/routing limit on bit-5 nets in the last
two blocks, and it is the thing standing between 125 MHz and 142.9 MHz.

# Power (measured, routed)

| figure | value |
|--------|------:|
| total on-chip | **2.913 W** |
| dynamic | 2.611 W |
| device static | 0.302 W |
| junction temp | 31.8 °C |
| confidence | Medium |

⛔ **VECTORLESS** — no SAIF. Same basis as sieve72's 2.518 W, so comparable *to that figure* and
to nothing harder. ⛔ **sieve72's 3.524 W INA260 board anchor does NOT transfer to this build:**
that was 17,509 LUT, this is 4× the fabric. **Board power for the 216 is NOT MEASURED** — there
is no wattmeter on this board under JTAG-only operation. Any candidates/J or ops/J figure for
the 216 would inherit an estimate and is therefore **not reported**.

⚑ One honest cross-read: the 216 draws 2.611 W dynamic **at 50 MHz** where sieve72 drew 2.219 W
**at 25 MHz**. Normalising dynamic power linearly in frequency puts the 216 *below* sieve72 at
equal clock despite 4× the LUT — consistent with a design whose datapath is wires. ⛔ That
normalisation is **derived, not measured**, and is offered as a reading, not a result.

# Throughput

| stage | cost | rate at 124.999 MHz |
|-------|-----:|--------------------:|
| **tick** — all 25,920 nodes advance | **1 cycle (8.0 ns)** | **3.240×10¹² node-ops/s** |
| readout drain, fabric (`rd_q`, 1 node/cycle) | 25,920 cycles (207 µs) | 4,823 full-state reads/s |
| readout drain, **host over JTAG/VIO** | **75.2 s measured** | **326.8–349.7 node-reads/s** |

**3.240×10¹² node-ops/s = 3.24 TOPS.** Each op is one exact multiplication in the binary
icosahedral group 2I by the fixed tick element, at **0 DSP and 0 arithmetic LUT** — the multiply
is group closure, realised as wires.

⛔ **The qualifier belongs with the number: the operand pair (g₅, g₆) is FIXED.** This is a group
action at 3.24 TOPS, **not a general quaternion multiplier.** A general quaternion multiply is
not what runs at this rate, and 0 DSP is not by itself a nativity test.

## ⚑ The wall is the drain, and on the 216 it is not a lever — it is the whole problem

The fabric completes a full 25,920-node state transition in **8.0 ns**. The host reads **one**
node in ~2.9 ms. Ratio **≈ 4.1×10⁸** host-side, and **≈ 6.7×10⁵** even against the fabric's own
1-node/cycle drain.

sieve72's ledger already named the lever — *"widen the drain, or hold state in the mass memory."*
On the 216 that lever is the entire cost structure: **58% of the logic and 100% of all 31,752
F7/F8 muxes exist to answer "what is at this address."** The standing finding is that the
question itself is the category error: *the datum is its own address.* ⇒ **Report a 32-bit
verdict, not state.**

# TOPS HEADROOM — four axes, and only one of them is small

| axis | now | headroom | gated by |
|------|-----|----------|----------|
| **clock** | 124.999 MHz | → 142.9 MHz = **1.14×** | **one bit lane (bit 5) in blocks 4–5.** Already 1.84× past static analysis. |
| **plates (FF)** | 216 plates, FF 78.79% | 49,685 free FF ÷ 7 = 7,097 nodes = 59 plates → **275 plates = 1.27×** | ⛔ this is the ceiling **for a fabric-FF store**, not the machine's |
| **logic** | 92.9% is address decode | removing it frees **79,940 LUT** → design becomes purely FF-bound at ~6,100 LUT | verdict-style readout + port-based injection |
| **hard memory** | DSP 0/1,248 · BRAM 0/144 · URAM 0/64 | **23.6 Mbit idle = 3.37 M nodes at 7 b ≈ 130×** | ⛔ **port-limited: 2 ports, not 25,920.** Cannot tick in one cycle. |

**In the current organisation, combined realistic headroom is ~1.45×** (1.14 clock × 1.27 plates)
→ **≈ 4.7 TOPS**, and it is **FF-bound, not LUT-bound, not DSP-bound, not clock-bound.**

**The 100× is in the untouched hard memory, and it is gated on the readout, not on the
arithmetic.** That is the same direction the architecture already points: the native endpoint is
the mass memory circulating under the tick, not a parallel fabric store — which trades the
1-cycle all-node tick for a port-serialised one. ⛔ **That trade is NOT MEASURED.** No build of
it exists and no number here describes it.

⚑ One unexplored axis, flagged not recommended: **LUT as Memory is 20 of 57,600.** Distributed
RAM is 3.69 Mbit of storage that costs no FF. It is port-limited like BRAM, and SRL — a
different primitive — is ruled out because it breaks coresidency.

# Honest ledger

- **Measured on routed silicon:** all utilization, the LUT attribution, the hold/setup margins,
  the four full-dump fmax points with fired controls, the 142.9 MHz bit-5 failure, the host
  drain rates. Artifacts in `reports/v02/`.
- **Measured from the routed checkpoint (no board):** power — and it is **vectorless**.
- **NOT MEASURED, stated as such:** board power for the 216 (no wattmeter under JTAG); ops/J and
  ops/$ (they would inherit the estimate); fmax between 125.0 and 142.9 MHz (not PLL-achievable);
  68 / 75 / 85 MHz (not PLL-achievable); the mass-memory organisation at any scale.
- **Retracted in this document:** "oracle-clean at 142.856 MHz," which I reported from a 6.67%
  strided subsample before the full dump contradicted it.
- **Corrected in this document:** the first fmax ladder's 68/75/85 "failures" were the clock
  never being set. `fmax_ladder.sh` now hard-gates on clock readback and records NOT MEASURED.
- **Still open:** T5 injection on silicon; rebuilding with `cell6_fwd.sv` for the intended
  permutation and its 36 ninety-cycles; repointing `verify_216.py` at the RTL; the inverse/mirror
  arm (`gen_cell6.py --inverse` fails its own gate); the isometric combiner, which the CO's own
  `COMBINER_PRINCIPLES_RESULTS.txt` shows `valid=NO` at 1+1, 3+3 and 36+36.

# Provenance

Appends to M01–M13; deletes nothing. Prior milestones stay readable as written.
New this milestone: `analysis/check_dump.py` · `tcl/fmax_ladder.sh` · `tcl/full_ladder.sh` ·
`tcl/hw_console.tcl` (STRIDE + measured drain timer) · `reports/v02/216inj_power_VECTORLESS.rpt` ·
`216inj_util_FULL.rpt` · `216inj_FMAX_FULLDUMP_062220Z.csv` ·
`216inj_FMAX_LADDER_COMBINED_062210Z.csv` · four full silicon dumps at 100 / 111 / 125 / 142.9 MHz.
`216inj_FMAX_LADDER.csv` is marked SUPERSEDED in place rather than replaced.
