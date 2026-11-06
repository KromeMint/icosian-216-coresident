% Recurrence sieve (2,3,5,7,11,13) — bit-exact on silicon, the scalable Benchmark #1
% Icosian Lattice Computer · KV260 / xck26
% 142247Z SEP 26

# Result

The **recurrence sieve** — a FIXED 8-spoke resident set that *ticks through* the window instead of one cell
per candidate — runs on real silicon (KV260 / xck26), **bit-exact to simulation and to the independent
oracle**. Window [2, 8642), full 2,3,5,7,11,13 filter:

```
count = 1664 (0x086f survivor-index checksum)   done = 1        <- matches sim & sw-model exactly
```

This is the scalable successor to the all-spatial `sieve72` (which was correct but capped at 8,640 by the
host-synth-RAM wall). Same window, **the deeper 7/11/13 filter**, and it scales to any window as *more ticks*.

# Architecture

8 resident spoke-cells (residues coprime to 30), each carrying c7,c11,c13. One **tick = +30** (the H30
equatorial transport = "advance to next integer"): carried residues advance by 30 mod p (+2/+8/+4), never
recomputed. 2,3,5 handled structurally by the wheel, seeded into the accumulators. Survivor count +
XOR-index checksum accumulate over ticks (8-wide, no wide combinational cone). **Seeds are FF-INIT
constants** — baked into config, so no reset-pulse dependency (avoids the seed-load bug that zeroed the first
spatial run). Window = tick count (289 ticks here); larger windows cost only ticks, no logic/memory.

# Measured (placed/routed, xck26)

- **Utilization: 1,413 LUTs (1.21%)**, 2,152 regs (0.92%), 1 BRAM, 0 DSP — **~8× smaller than the spatial
  sieve72 (10.1%)**, and window-unbounded. Synth peaked 3.6 GB / 5.2 GB free — no OOM (vs the spatial's
  164 MiB crisis).
- **Timing:** met at 25 MHz, WNS +13.88 ns → critical path ~26 ns → **fmax ≈ 38 MHz** (the +30-mod-p +
  8-wide accumulate is the path).
- **Power:** 2.509 W total on-chip — *vectorless estimate, not a wattmeter*; dominated by the PS + ILA
  overhead, not the 1.2% compute fabric.

# Candidates / joule

The recurrence advances **30 integers per cycle** (one wheel-turn), *continuously* — versus the spatial
build's 1-candidate/cycle serial readout. So **sustained ≈ 30 × 24.8×10⁶ / 2.509 ≈ 3.0×10⁸ candidates/J**,
**~30× the spatial's sustained (9.9×10⁶)**, and it holds *constant at any window size*. The spatial retains
a higher one-clock *peak* (8.6×10¹⁰, ≤8640 only, unscalable); the recurrence wins the honest sustained +
scalable metric.

# Prime-test benchmark (correctness + yield)

Correct **prime pre-filter** — **zero false negatives** (any prime >5 is coprime to 30 → survives; 2,3,5
exempt), verified vs oracle. 2,3,5,7,11,13 → keeps 19% (1664 of 8640), **yield 64.7%** primes among
survivors, **5.19× reduction** to the downstream primality test. Software-proven to scale: same 8 cells
sieve **3,000,000** candidates → 216,816 primes, still 0 false negatives.

# Reproduce

```
source /tools/Xilinx/2026.1/Vivado/settings64.sh ; cd silicon
vivado -mode batch -notrace -source scripts/sieve_recur_build.tcl     # synth->impl->bitstream (small, fast)
xsdb scripts/bringup.tcl
BITF=$PWD/bitstream/sieve_recur.bit LTXF=$PWD/bitstream/sieve_recur.ltx \
  CSVOUT=build/silicon/sieve_recur.csv vivado -mode batch -source scripts/scan15_capture.tcl
```

# Honest status / next

- **Bit-exact on silicon: done** (1664/0x086f); RTL matches the software model and the oracle.
- Power is an estimate; the recurrence's win is *sustained + scalable* candidates/J, not peak.
- Next levers (not built): runtime-programmable window (one bitstream, any range via PS/VIO); parallel banks
  (1.2% LUT leaves room for many engines); deeper wheel (17,19,23,…); on-chip primality stage; measured
  power via board INA sensors.
