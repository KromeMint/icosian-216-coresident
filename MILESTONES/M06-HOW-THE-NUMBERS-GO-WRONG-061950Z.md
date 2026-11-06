# M06 — STEP BY STEP: HOW THE 100 MHz NUMBERS ARE COMPUTED WRONG

**Stamped `061950Z NOV 26`** · every link below is read from the RTL, not inferred.
Data: `reports/v02/scan15_100MHz_THE_120_VALUES.txt` · supersedes nothing; extends M05.

**CO's question:** *"I want a step by step report of how those numbers are computed wrong at
100mhz. How does traversing geometry change the geometric relationships."*

## 0. The state is (ANGLE, RADIUS) and the radius is a POWER OF TWO

Each node is **9 words**: 8 coefficient words (4 quaternion components × 2 ℤ[φ] coefficients) plus
**one scale word `s`**. The represented value is **`q / 2^s`**. `golden_machine_p2.sv:52` wires
`rd_s = mem[vbase+8]` — the ILA's `rd_s` **is** that scale word, and `machine_init.hex` holds
`s = 1` for all 120 nodes.

⇒ This is the `(angular, radial)` pair, made concrete in silicon, with the radial coordinate a
**base-2 exponent** rather than a φ-exponent.

## 1. One tick, as the hardware implements it

| step | file | what happens to `q` | what happens to `s` |
|---|---|---|---|
| `C(q) = g₅·q·g₆`, two quaternion multiplies | `golden_tick_p2.sv` | — | — |
| `golden_mul`: `(a,b)(c,d) = (ac+bd, ad+bc+bd)` — 4 int mult, 3 add | `golden_mul.sv` | grows | — |
| `golden_qmul`: `ssum = sp + sq; sr = ssum[W-1:0]` | `golden_qmul.sv:77-78` | — | **`s += 1` per multiply** |
| `g₅`/`g₆` are literals with `sp = 1` | `golden_tick_p2.sv:15-20` | — | ⇒ **`s += 2` per tick** |
| `golden_norm_full`: up to **8** chained `golden_norm` in **one combinational cone** | `golden_norm_full.sv` | shifts right | **`s -= 1` per step that fires** |
| one `golden_norm`: *"if all eight lanes are even and not all zero, shift each lane and decrement s. **Value is unchanged.**"* | `golden_norm.sv` | `lane >>> 1` | `s_in - 1` |

⇒ **In steady state the two balance:** `s += 2` from the multiplies, `s -= 2` from the two
normalize steps the comment says icosian ticks need. `s` stays at its canonical value and `q`
stays inside 16 bits. **That balance IS what keeps the representative on the unit shell.**

## 2. Why that cascade is the critical path

`golden_norm_full` is the **only unregistered logic between two flip-flops in the tick**
(`golden_tick_p2.sv`: *"normalize (combinational) then register the output (stage 5)"*). It is
**8 steps deep**, and each step's `all_even = &(~q_in[k*W])` enable depends on the **previous
step's shifted output** — a serial dependency chain of 8 shift-and-test stages with no register
in between. Only 1–2 of the 8 ever do work; all 8 are in the path.

## 3. The failure, and its arithmetic signature

At 10 ns the cone does not settle. The output register captures the **pre-normalize** value:
`did` never resolves true, **no lane is shifted, and `s` is never decremented.**

```
per tick:   s += 2   ·   q doubles twice   ·   nothing divides back
after 15 scans:  s = 1 + 2x15 = 31
MEASURED rd_s at 100 MHz = 0x1f = 31          EXACT MATCH
MEASURED rd_s at  50 MHz = {0, 1}             s held canonical, normalize firing
```

⇒ **`s = 31` is not a corrupted value. It is the exact arithmetic signature of the normalize
cascade firing ZERO times across all fifteen scans.**

Then the magnitude: `q` grows by **2³⁰** where normalization should have held it, against a
signed 16-bit lane range of **±32,767**. `2¹⁵ = 32,768`, so the lanes wrap at about tick 15 —
which is exactly where the capture is taken, and exactly why the coefficients fill the full
±32,767 range.

**Wrapping is modular, not geometric.** That is why the captured set is closed under nothing:
negation 0/120, tick 0/120, gcd 1, golden norms arbitrary 31-bit values instead of `{−1,1,4}`.

## 4. THE ANSWER: traversing the geometry did NOT change the geometric relationships

The tick is **exact** in `(q, s)` — a normalize step changes `q` and `s` together and leaves
`q/2^s` identical, which is why the source says *"Value is unchanged."* The angular relationships
were never altered.

⇒ **What failed is the renormalization that keeps `q` inside the word. The RADIUS ran away by
2³⁰ until the coordinates overflowed their container.** The geometry is the last casualty, not
the first: radial runaway → word overflow → loss of the angular data, in that order.

## 5. ⚑⚑ WHAT THIS SAYS ABOUT 128 BITS VS 7

**The 7-bit label form cannot fail this way.** There is no scale word to run away, no coefficient
to overflow, no normalize cascade to miss. A timing failure in the label machine yields a **wrong
label** — still one of the 120, still inside the geometry, still closed under the tick. In the
coordinate form a timing failure **leaves the algebra entirely.**

⇒ **The pointer representation is structurally ERROR-CONFINING, not merely cheaper.** The label
*is* the constraint: it can only name a vertex. Coordinates have no such constraint, and nothing
in the datapath projects them back. That is a new reason to prefer it, and it comes from
tonight's failure rather than from theory.

## 6. ⛔ MY OWN READOUT MISS

`ovf` **exists and would have said this outright**:
`ovf = |movf | |aovf | (ssum != sign-extend(sr))` — `golden_qmul.sv:79` — i.e. it fires when the
scale sum itself overflows. `golden_tick_p2` carries and aligns it. **The ILA probe set captures
`rd_q` and `rd_s` but not `ovf`.** The design had a built-in detector for precisely this failure
and the instrumentation left it out. ⇒ **When a design exposes an error flag, PROBE IT.** I spent
four tests reconstructing what one wire was already reporting.
