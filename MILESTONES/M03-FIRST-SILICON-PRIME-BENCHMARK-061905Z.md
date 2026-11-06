# M03 — FIRST SILICON RESULTS OF THE WATCH: THE PRIME PRE-FILTER, FOUR DECADES OF WINDOW

**Stamped `061905Z NOV 26`** · HAILO, on watch alone with the chip · **reports: `reports/v02/`**

## What is on the board, stated precisely

⛔ **There are NO September remnants on the silicon.** FPGA configuration is volatile and the PL
was **measured empty** before any of this: `fpga -state` → *"FPGA is not configured"*, A53 #0 at
`pc: 0x4`. What survived from September is the **bitstream on disk** (`sieve_recur.bit`,
`sieve_recur_prog.bit` + `.ltx`, dated 21 Sep) and the fact that it still works on this part.
I programmed it over JTAG at `061900Z`.

## Setup, measured not assumed

```
part        xck26  (idcode 04724093, cable Xilinx X-MLCC-01 XFL1BXJ4KJR3A)
PL clock    25.000 MHz   PL0_REF_CTRL = 0x01012800 = IOPLL 1000.0 / 40 / 1
JTAG TCK    1 MHz        (set_property PARAM.FREQUENCY 1000000)
```

⛔ **THE PL CLOCK IS PER-BITSTREAM.** `sieve_recur` fmax is ~38 MHz (met at 25, WNS +13.88). I had
the PL at 100 MHz for the 216 build; programming the sieve there would have violated its timing
and produced plausible-looking wrong numbers. ⛔ And `bringup.tcl` **hardcodes PL0 back to 5 MHz**,
so the order is **bringup FIRST, then setpl** — I did it backwards once and the readback caught it.

## 1. Bit-exact to the September oracle

`sieve_recur.bit`, window [2,8642), filter 2,3,5,7,11,13, ILA capture, 1024 samples:

```
MEASURED ON SILICON  count=1664  chk=0x086f  done=1   stable over ALL 1024 samples
SEPTEMBER ORACLE     count=1664  chk=0x086f  done=1   (RECURRENCE_SIEVE_ON_SILICON.md, 142247Z SEP 26)
                     >>> MATCH, BIT-EXACT <<<
```

## 2. The window sweep — one bitstream, no rebuild

`sieve_recur_prog.bit`, VIO-driven (`nmax/go/count/chk/done/ticks`):

| nmax | count | chk | ticks | ticks × 30 |
|---:|---:|---|---:|---:|
| 8,642 | 1,664 | `0x00086f` | 288 | 8,640 |
| 30,002 | 5,761 | `0x004046` | 1,000 | 30,000 |
| 300,002 | 57,547 | `0x00162c` | 10,000 | 300,000 |
| 3,000,002 | 575,431 | `0x3512c8` | 100,000 | 3,000,000 |

⚑ **NEGATIVE CONTROL FIRES:** the count changes at every window, so it is **not a baked
constant**. A sieve that returned 1664 regardless of ticks would be a ritual, not a measurement.
⚑ **`ticks = window / 30` exactly at all four points** — the "one tick = +30" equatorial transport
confirmed directly on hardware, not inferred.

## 3. Independent cross-check, against theory rather than against ourselves

Survivors should be `N × (8/30)(6/7)(10/11)(12/13) = N × 0.19180`:

| window | predicted | measured | ratio |
|---:|---:|---:|---:|
| 8,640 | 1,657 | 1,664 | 1.004 |
| 30,000 | 5,754 | 5,761 | 1.001 |
| 300,000 | 57,540 | 57,547 | 1.000 |
| 3,000,000 | 575,400 | 575,431 | 1.000 |

⇒ This is a **third** witness, and deliberately not one of my own methods: the September oracle,
the hardware, and closed-form wheel density all agree.

## 4. What this is NOT — honesty bounds

- ⛔ This is a **prime PRE-FILTER**, not a primality test. It removes multiples of 2,3,5,7,11,13.
  0 false negatives is structural (any prime > 13 is coprime to all of them), not a measurement.
- ⛔ **Throughput and energy: NOT MEASURED.** The September doc's 2.509 W is a **vectorless
  estimate, not a wattmeter**, and its ~3.0×10⁸ candidates/J inherits that. I have not metered
  this board.
- ⛔ `silicon/BENCHMARK_RESULTS.md` is **SIMULATION** by its own header — π(10⁸)=5,761,455 and that
  whole battery are sim figures and are **not** cited here.
- ⛔ The published 0 FN / 0 FP for the full stack is **BPSW's, not the fold's**: the Frobenius fold
  is one-sided (FN=0 always, FP=25 at 2e5); 78,498/78,498 needs the base-2 Fermat companion.
- ⚠ Yield falls with window, as it must: 64.7% primes among survivors at 8,640 vs
  π(3e6)/575,431 = 216,816/575,431 = **37.7%** at 3e6.

## 5. Where the 216 stands

`ring216_inj` (the A+B coresident 216 **with injection**) is still routing — ~3.5 h, Phase 5.3
Global Iteration 2, and **WNS is currently −0.659** (was +3.022 in iteration 1). If it does not
recover, it fails its own WNS gate and **will not be programmed**; I would relax the constraint or
cut injectable cells rather than put a timing-violating bitstream on the board.

⛔ **MY SEQUENCING ERROR, recorded because it cost real time:** the prime suite never depended on
the 216 build. I let the board sit **idle for ~4 hours** behind a route while nine proven
bitstreams sat on disk. The CO asked *"have we been able to get anything on the board... or is
this all still sim?"* and the answer was nothing. **Independent work should have run in parallel
from the first hour.**

---

## 6. ADDENDUM `061920Z` — THE QUATERNION MACHINE, AND AN AUDIT THAT PASSED DIRTY ON SILICON

`scan15.bit` is the **W=16 quaternion** engine — `rd_q` is 128 bits wide: 4 components × 2 ℤ[φ]
coefficients × 16 bits. This is the full-coordinate form, the one the 7-bit label replaces.

### The strict oracle, rebuilt from first principles
`silicon/RESULTS.md` claims *"the stream is an exact cyclic rotation of a 120-value simulation
reference: 1024/1024 samples match, all 120 distinct antipode values, zero out-of-set."*
I rebuilt that reference from `sim/generated/machine_init.hex` rather than diffing against a
September capture — comparing a measurement to a previous measurement is one witness, not two.
⚑ Verified from his data: **`−V[i] == V[119−i]` for 120/120 vertices**, so the antipode map is
exactly `119−n`.
⚑ **ENCODING NOTE, measured:** `machine_init.hex` stores **doubled** coordinates, so the 8 integer
units `±1,±i,±j,±k` appear there as `±2` while the hardware emits them as `±1`. The rule is
halve-when-all-even. Exactly those 8 mismatched before the rule was applied — 112/120 — which is
how the convention was identified rather than guessed.

### Result at 50 MHz
```
SET   : 120/120 antipodes present, 0 out-of-set, 0 missing
ORDER : perfect arithmetic scan, delta=1, 1023/1023 transitions
```

### ⛔⛔ THE FMAX SWEEP, AND WHY "120 DISTINCT" IS NOT A TEST
| clock | distinct | out-of-set | missing | order | verdict |
|---:|---:|---:|---:|---:|---|
| 50 MHz | 120 | 0 | 0 | 1023/1023 | **PASS** |
| 83 MHz | 106 | 72 | 86 | n/a | FAIL |
| 100 MHz | **120** | **119** | **119** | n/a | FAIL |

⇒⇒ **AT 100 MHz THE DESIGN IS COMPLETELY BROKEN AND STILL EMITS EXACTLY 120 DISTINCT VALUES.**
My first check counted distinct values only. It would have declared a 3.3× fmax improvement that
does not exist. **The set must be checked for membership and the order for sequence; cardinality
alone is an audit that passes dirty**, and here it is demonstrated on live silicon instead of
argued. Same class of error as reading `8` on a clean build (`030936Z`).

### The narrowed sweep — every PASS is bit-exact, not merely 120-distinct
| clock | distinct | out-of-set | missing | order | verdict |
|---:|---:|---:|---:|---:|---|
| 50 MHz | 120 | 0 | 0 | 1023/1023 | **PASS** |
| 55 MHz | 120 | 0 | 0 | 1023/1023 | **PASS** |
| 62 MHz | 120 | 0 | 0 | 1023/1023 | **PASS** |
| 66 MHz | 120 | 0 | 0 | 1023/1023 | **PASS** |
| 71 MHz | 120 | 0 | 0 | 1023/1023 | **PASS** |
| 83 MHz | 106 | 72 | 86 | n/a | **FAIL** |
| 100 MHz | 120 | 119 | 119 | n/a | **FAIL** |
| 125 MHz | 120 | 119 | 119 | n/a | **FAIL** |

MEASURED: highest PASS **71 MHz** · lowest FAIL **83 MHz** -> fmax in (71, 83] MHz

⇒ **MEASURED fmax for single-cycle `scan15`, this part, this session, strict set+order oracle.**
The unpipelined design clears a clock the doc credits to the *pipelined* variant (~56 MHz) and
more than doubles its own ~30 MHz figure.
⚠ The doc's number came from a clock-sweep where *"the last fully-clean point is the functional
fmax"*; mine is the same method with a stricter correctness test, on this part, tonight. I am not
calling their number wrong — I am reporting what this board does now.

---

## 7. `061930Z` — THE 216 ROUTE AT 100 MHz DID NOT CONVERGE. KILLED AND RELAXED.

**Attempt 1, `top_216inj` @ PLFREQ=100 (10.00 ns):** killed after ~4 h 20 m of CPU.
Evidence kept, not deleted: `reports/v02/216inj_100MHz_ATTEMPT1_FAILED_route.log` and
`..._FAILED_timing.txt`.

```
7 global routing iterations attempted
WNS frozen at -0.553 ns across iterations 2 and 3   (TNS -15.638, WHS -0.069, THS -12.259)
overlaps RISING at the end: 21,638 -> 30,376
```

⇒ **DIAGNOSIS: over-constrained, not broken.** −0.553 ns on a 10 ns target means the design
closes near **90 MHz**. The router was spending every iteration trading congestion for 0.5 ns it
was never going to find. Static WNS across two full iterations with rising overlaps is the signal
to stop, not to wait.

⇒ **DECISION: relax the constraint, do not shrink the machine.** The fabric clock is mine to set
(`setpl.tcl`), and the only hard lower bound is JTAG TCK for the debug hub. I will run this at
50–66 MHz regardless, so a design closed at 83 MHz has margin to spare. **Attempt 2 is
PLFREQ=83 → 12.05 ns**, which also gives the router slack and should converge far faster.
⛔ I did NOT cut injectable cells or change the organization to buy timing. The machine is the
deliverable; the clock constraint is a knob.

⚑ **AND THE GATE IS NOW REAL:** `write_bitstream` is **not** gated on slack in Vivado — attempt 1
would have produced a `.bit` with all four resource gates passing clean and timing violated.
`build216inj.tcl` now hard-errors on `WNS < 0` or `WHS < 0`. Attempt 1 predates the gate; attempt
2 cannot pass dirty.
