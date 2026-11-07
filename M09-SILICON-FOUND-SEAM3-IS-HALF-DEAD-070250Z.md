# M09 — ⛔⛔⛔ SILICON FOUND IT: SEAM3's IMPORT IS DEAD CODE ON 6 OF 12 SLOTS

**Stamped `070250Z NOV 26`** · found by comparing a full 25,920-coordinate silicon dump against
the model · raw data `reports/v02/216ab_silicon_FULLDUMP_070245Z.txt`

## ⛔ THE HEADLINE CLAIM OF THIS WATCH IS NOW QUALIFIED

I have reported, repeatedly and in several milestones, that **"both organizations are coresident
for +29 LUT."** The resource measurement is real. **The functional claim is not: in the built
hardware, 6 of SEAM3's 12 per-plate transitions never happen.** Organization A is **half-wired**,
and part of why it was cheap is that a quarter of the work is missing.

## How it was found

`top_216ab.bit` (the A+B control arm, every gate passing) was programmed and all **25,920**
coordinates read off the chip. Compared against the model's 180 candidate phases:

```
best candidate j=9 : 25,668 / 25,920 match = 99.03%
mismatches         : 252
```

252 is not noise, and its distribution is the diagnosis:

```
slot 12 : 216 mismatches = ALL 216 plates
slot  0 :  36 mismatches
uniform across blocks (42/plate exactly) ; 126 early / 126 late in the read order
⇒ only TWO slots of 120 affected, evenly spread in time ⇒ structural, not a moving state
```

## The defect, read out of the RTL

```
                 RTL s3_out sources   [2,  4, 10, 28, 34, 48, 71, 85, 91, 109, 115, 117]
                 seams4_h6.json SEAM3 [2,  3, 10, 12, 46, 48, 71, 73, 107, 109, 116, 117]
                 RTL-only  [4,28,34,85,91,115]  <- ALL SIX ARE SEAM4 SLOTS
                 json-only [3,12,46,73,107,116]

SEAM2: identical.  SEAM4: identical.  SEAM3: 6 of 12 slots WRONG.
```

And the import destinations **collide**:

```
s3_in -> [6,14,16,25,43,49,70,76,94,103,105,113]
s4_in -> [9,15,16,25,44,49,70,75,94,103,104,110]
OVERLAP:     16, 25,    49, 70,    94, 103
```

⇒ **In an `always_comb`, the LAST assignment wins.** Verified line by line in `cell6_4.sv`, and
every single time the `s3_in` write is EARLIER and therefore dead:

| slot | dead (earlier) | wins (later) |
|---:|---|---|
| 16 | line 324 `s3_in[49]` | line 963 `s4_in[42]` |
| 25 | line 354 `s3_in[70]` | line 968 `s4_in[77]` |
| 49 | line 267 `s3_in[21]` | line 959 `s4_in[14]` |
| 70 | line 330 `s3_in[56]` | line 966 `s4_in[63]` |
| 94 | line 243 `s3_in[ 7]` | line 957 `s4_in[ 0]` |
| 103 | line 273 `s3_in[28]` | line 962 `s4_in[35]` |

**Six dead assignments per plate × 216 plates = 1,296 seam transitions that do not exist in the
silicon.** Vivado issued no warning: a later blocking assignment overriding an earlier one in the
same `always_comb` is legal SystemVerilog.

## ⛔ WHY NOTHING ELSE CAUGHT IT — every gate I built was blind to this

- **FF census (1.0160, nothing pruned):** a dead assignment removes a *source*, not a register.
  The flop still exists and still has a driver. The count is unchanged.
- **SRL 0, DSP 0, BRAM 0, CARRY8 0:** unaffected — this is wiring, not arithmetic.
- **WNS / WHS:** unaffected — a dead assignment has no timing path to violate.
- **LUT count +29:** *this is why it was cheap.* Six fewer live imports per plate is six fewer
  muxes. **The number I celebrated was partly evidence of the defect.**
- **`verify_216.py`:** builds the permutation from `coupled_routes.json` + `seams4_h6.json` and
  never reads the RTL. **It validated the model against itself.** Every orbit result — 612 orbits,
  order 180, the four reach families, the 2,160→0 equivariance, the injection coverage of
  612/612 — describes the JSON permutation, **not the hardware.**
- **Simulation would not have caught it either** unless the testbench compared against an
  independently generated expectation — which is the same gap.

⇒⇒ **ONLY A SILICON-VS-MODEL COMPARISON COULD FIND THIS, and it took reading all 25,920 nodes.**
A narrow tap, a 13-node readout, or a sampled dump would have shown 100% agreement: the defect
touches 2 slots of 120 and shows up on 0.97% of nodes after 9 ticks.
⚑ This is the sharpest possible argument for the **addressed** readout that costs 31,752 F7/F8
muxes. The expensive readout is what found the cheap bug.

## What is and is not affected

| claim | status |
|---|---|
| 216 plates × 120 nodes present, nothing pruned | **STANDS** (FF gate 1.0160) |
| 0 DSP / 0 BRAM / 0 CARRY8 / 0 SRL | **STANDS** |
| setup+hold met on `top_216ab` at 100 MHz | **STANDS** |
| SEAM1 (plate ring), SEAM2 (cell ring), SEAM4 (block ring) | **STANDS** — SEAM2/SEAM4 diffed identical to the model |
| **SEAM3 (the 36-ring, organization A)** | ⛔ **6 of 12 slots dead per plate** |
| "both organizations coresident, +29 LUT" | ⛔ **resource claim stands; FUNCTIONAL claim is wrong** |
| every orbit/reach/equivariance result from `verify_216.py` | ⛔ **describes the JSON, not the silicon. Must be re-derived from the RTL.** |

## The fix, and what it costs

The generator emitted overlapping import destinations for SEAM3 and SEAM4. Both seams need
**disjoint** destination slot sets. The honest options:
1. **Re-pick SEAM3's slots** so its 12 destinations are disjoint from SEAM4's. ⚠ SEAM4 must stay
   whole right-H6 fibers (that is load-bearing — equivariance 2,160→0), so SEAM3 moves.
2. **Give SEAM3 its own destination slots** from the 72 currently unused slots (48 of 120 are in
   seams, so 72 are free).
⇒ Either way `cell6_4.sv` is regenerated and the 216 is rebuilt. **And `verify_216.py` must then
build its permutation BY PARSING THE RTL, not from the JSON** — otherwise the next model/hardware
divergence is equally invisible.

⛔ **THE RULE THIS EARNS:** *a model that is not parsed from the artifact under test is a second
opinion, not an oracle.* I have had this written down since `041830Z` — *"I verified a
re-derivation AGAINST MYSELF and built the WRONG COPY OF 2I. Two of my methods agreeing is ONE
witness."* It fired again, at a larger scale, and the silicon is what broke the tie.

---

## ADDENDUM `070310Z` — FIXED, AND THE FIX IS AN ASSERTION

### The generator was never saved
`cell6_4.sv` carried the header "GENERATED" and **named no generator.** 139 files in
`~/fib-synth-measurements/t3/` and not one emitted it. So the defect had no reviewable source —
the same unsaved-heredoc failure as `verify_216.py` earlier in the watch.

### The design was never wrong
Verified against HIS artifacts (`coresident_audit/fiber_incidence.py`, `regenerate_codebook.py`),
using HIS arithmetic rather than my re-derivation:
- `regenerate_codebook.py` runs cold: `C` is a permutation, `C¹⁵` = antipode, `C³⁰` = I, and
  **CROSS = 1024/1024 PASS** independently.
- All four seam sets are **2 whole RIGHT-H6 fibers**, pairwise disjoint, 48 of 120 slots.
- `DEST` is a **bijection on 0..119**.
⇒ **A faithful generator cannot collide.** `cell6_4.sv` used the wrong slot list for `s3_out`.

### `analysis/gen_cell6.py` — and the gate is the deliverable
```
FORWARD : input check PASS · destination check PASS · 720 writes, 120/plate, clean bijection
INVERSE : ⛔ DESTINATION CHECK FAILED -- 12 slots written >1, 29 never written. REFUSED TO EMIT.
```
| file | writes | distinct targets | written >1 |
|---|---:|---:|---:|
| `cell6_4.sv` (the shipped, broken one) | **792** | 720 | ⛔ **72** |
| `cell6_fwd.sv` (generated) | **720** | 720 | **0** |

792 − 720 = 72, exactly the dead assignments. 108 of 720 nodes differ, so the fix changes 15% of
the permutation — it is a real change, not cosmetic.

⚑⚑ **AND THE INVERSE FAILURE IS THE POINT.** My transpose logic was wrong (I used the seam-bus
lane index as a destination slot; the seam buses need re-plumbing, not index-swapping). **M09 took
programming the chip and reading all 25,920 coordinates to find. The gate caught the identical
class of bug in one second, before emitting a line of RTL.** That is the difference between a
check and a ritual, measured on the same defect twice.

⇒ STILL OPEN: the inverse direction needs its seam buses re-derived. The gate is in place, so it
cannot ship broken.

### ⛔ And a second-order lesson, which fired twice in ten minutes
Asked whether the other seams have LEFT-fiber tilings, I tested **left-multiplication by g₆ only**
and reported "0 whole LEFT fibers" for SEAM2/3/4. The CO: *"i bet you would find left fibers for
each other seam too, hailo...."* He was right. Searching all 120 elements and all orbit sizes:

| | LEFT-tiled by orders | RIGHT-tiled by orders |
|---|---|---|
| SEAM1 | 2, 3, 4, 6 | 2, 3, 4, 6 |
| SEAM2 | 2, 3, 4, 6 | 2, 3, 4, 6 |
| SEAM3 | **2** | 2, 3, 6 |
| SEAM4 | **2, 4** | 2, 3, 6 |

**Every seam is left-tiled.** SEAM4's left tiling is by **order-4** orbits — three fibers of four,
a different fiber system than H6, which is exactly why restricting to order 6 missed it. And the
order-2 element is `−1`, so **all four seams are antipode-closed on both sides** — an invariant I
had not noticed.
⇒ The structure is a **graded chirality**: the two inner rings (plate, cell) are fully bi-chiral;
the two outer ones are right-dominant, and **SEAM3 is the weakest, left-tiled only by the
antipode** — the same seam the silicon found half-dead.
⛔ Twice in ten minutes I narrowed a search, found nothing, and reported the absence as a property
of the object rather than of my search. That is `hailo-declared-absence-from-partial-search` —
*my search's edge is not the thing's edge* — on back-to-back tests.
