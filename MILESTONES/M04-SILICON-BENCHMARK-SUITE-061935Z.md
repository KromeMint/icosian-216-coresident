> ⛔⛔ **SUPERSEDED IN PART by [M07](M07-OPERABLE-BANDS-NOT-AN-FMAX-062000Z.md) `062000Z`:**
> the "measured fmax ∈ (71,83] MHz" in §3 is **RETRACTED**. It assumed the failure is
> monotonic in frequency. It is not — `RPLL/5 = 213.331 MHz` is canonical while
> `RPLL/7 = 152.379 MHz` is in runaway. Correctness is BANDED and there is no single fmax
> to quote. Everything else in this file stands as measured.

# M04 — THE SILICON BENCHMARK SUITE: THREE ENGINES, MEASURED ON THE BOARD

**Stamped `061935Z NOV 26`** · HAILO · board: AMD Kria KV260, `xck26-sfvc784-2LV-c`
**Raw data: `reports/v02/`** · supersedes nothing; `reports/v01/` is the pre-silicon control arm.

Every number below was taken from the physical part tonight. Where a figure is inherited,
modelled, or not measured, it says so.

## Setup — measured, per bitstream

```
part      xck26 (idcode 04724093)   cable Xilinx X-MLCC-01 XFL1BXJ4KJR3A (FT4232H)
JTAG TCK  1 MHz  (set_property PARAM.FREQUENCY 1000000)
PL clock  set per bitstream via tcl/setpl.tcl, register readback asserted every time
```
⛔ **The PL clock is per-bitstream and the constraint is TWO-SIDED:** upper bound = the design's
fmax; **lower bound = JTAG TCK, because the debug hub dies below it** and the debug hub is the
only readout. 5 MHz fabric with the default 15 MHz TCK loses the ILA entirely.
⛔ `bringup.tcl` hardcodes PL0 back to 5 MHz ⇒ **bringup FIRST, then setpl.**

## 1. Prime pre-filter — two architectures, same part, same window

| | `sieve72` (spatial) | `sieve_recur` (recurrence) |
|---|---:|---:|
| filter | 2,3,5 | 2,3,5,7,11,13 |
| **survivors @ window 8,640** | **2,307** | **1,664** |
| checksum | `0x0b42` | `0x086f` |
| closed-form prediction | 2,304 → ratio **1.0013** | 1,657 → ratio **1.0041** |
| reduction | 3.75× | **5.19×** |
| yield vs π(8642)=1,076 | 46.6% | **64.7%** |
| LUT (doc, not re-measured) | 10.1% | 1.21% |
| window | capped at 8,640 | **unbounded — window IS the tick count** |

⚑ `sieve_recur` is **bit-exact to the September oracle** (`count=1664`, `chk=0x086f`, `done=1`,
stable over all 1024 ILA samples).
⚑ The 64.7% yield reproduces the September doc's figure, computed here independently from
π(8642). ⇒ **Three witnesses that are not each other: the doc, the hardware, and closed-form
wheel density.**

## 2. The window sweep — one bitstream, four decades, no rebuild

`sieve_recur_prog.bit`, VIO-driven (`nmax/go/count/chk/done/ticks`):

| nmax | count | chk | ticks | ticks×30 | predicted (N×0.19180) | ratio |
|---:|---:|---|---:|---:|---:|---:|
| 8,642 | 1,664 | `0x00086f` | 288 | 8,640 | 1,657 | 1.004 |
| 30,002 | 5,761 | `0x004046` | 1,000 | 30,000 | 5,754 | 1.001 |
| 300,002 | 57,547 | `0x00162c` | 10,000 | 300,000 | 57,540 | 1.000 |
| 3,000,002 | 575,431 | `0x3512c8` | 100,000 | 3,000,000 | 575,400 | 1.000 |

⚑ **NEGATIVE CONTROL FIRES** — the count changes at every window, so it is not a baked constant.
⚑ **`ticks = window/30` exactly at all four points** ⇒ "one tick = +30" confirmed on hardware.

## 3. The quaternion engine, and a measured fmax

`scan15.bit` — W=16 ℤ[φ] quaternions, `rd_q` 128 bits (4 components × 2 coefficients × 16 b).
Oracle rebuilt from `sim/generated/machine_init.hex`, **not** diffed against a September capture:
`−V[i] == V[119−i]` verified for **120/120** vertices, so the antipode map is exactly `119−n`.

| clock | distinct | out-of-set | missing | order | verdict |
|---:|---:|---:|---:|---:|---|
| 50 MHz | 120 | 0 | 0 | 1023/1023 | **PASS** |
| 55 MHz | 120 | 0 | 0 | 1023/1023 | **PASS** |
| 62 MHz | 120 | 0 | 0 | 1023/1023 | **PASS** |
| 66 MHz | 120 | 0 | 0 | 1023/1023 | **PASS** |
| 71 MHz | 120 | 0 | 0 | 1023/1023 | **PASS** |
| 83 MHz | 106 | 72 | 86 | n/a | FAIL |
| 100 MHz | **120** | **119** | **119** | n/a | FAIL |
| 125 MHz | 120 | 119 | 119 | n/a | FAIL |

⇒ **MEASURED fmax ∈ (71, 83] MHz**, against the doc's ~30 MHz single-cycle / ~56 MHz pipelined.
The **unpipelined** design clears what pipelining was credited with. Reported as *this part, this
session, stricter oracle* — not as a correction to September, whose number came from a clock sweep
as well.

⛔⛔ **AND THE MOST USEFUL RESULT OF THE NIGHT: AT 100 MHz THE DESIGN IS COMPLETELY BROKEN AND
STILL EMITS EXACTLY 120 DISTINCT VALUES.** 119 of 120 are out-of-set. My first check counted
distinct values and would have reported a 3.3× fmax gain that does not exist. **Cardinality is not
correctness.** The set must be checked for membership and the stream for order. Same family as
reading `8` on a clean build (`030936Z`) — demonstrated here on live silicon rather than argued.

⚑ Encoding identified by measurement: `machine_init.hex` stores **doubled** coordinates, so the 8
integer units `±1,±i,±j,±k` appear as `±2` where the hardware emits `±1`. Exactly those 8
mismatched (112/120) until halve-when-all-even was applied.

## 4. NOT MEASURED — stated so nothing here is over-read

- ⛔ **Throughput and energy.** September's 2.509 W is a **vectorless estimate, not a wattmeter**,
  and its ~3.0×10⁸ candidates/J inherits that. I have not metered this board. No J/op is claimed.
- ⛔ **This is a prime PRE-FILTER, not a primality test.** 0 false negatives is structural (any
  prime > 13 is coprime to 2,3,5,7,11,13), not an experimental finding.
- ⛔ The published **0 FN / 0 FP is BPSW's, not the fold's**: the Frobenius fold is one-sided
  (FN=0 always, FP=25 at 2e5); 78,498/78,498 needs the base-2 Fermat companion.
- ⛔ `silicon/BENCHMARK_RESULTS.md` is **SIMULATION** by its own header. π(10⁸)=5,761,455 and that
  whole battery are sim figures and are **not** cited here.
- ⛔ LUT/FF utilisation for the sieves is quoted **from the September docs**, not re-measured
  tonight — only functional behaviour and fmax were re-measured.

## 5. The 216 — still not on the board

`ring216_inj` attempt 1 at PLFREQ=100 **did not converge**: 7 global routing iterations, ~4 h 20 m
CPU, WNS frozen at −0.553 ns, overlaps rising 21,638 → 30,376. Killed `061930Z`; log and timing
preserved in `reports/v02/216inj_100MHz_ATTEMPT1_FAILED_*`. Attempt 2 is running at PLFREQ=83
(12.05 ns). **No cells cut, no organization changed** — the clock constraint is a knob, the
machine is the deliverable.
