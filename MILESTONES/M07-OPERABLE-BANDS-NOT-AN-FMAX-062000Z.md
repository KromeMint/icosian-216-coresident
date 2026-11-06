# M07 — CORRECTNESS IS BANDED, NOT MONOTONIC. "fmax" IS THE WRONG CONCEPT.

**Stamped `062000Z NOV 26`** · data: `reports/v02/scan15_*div*_061955Z.csv`
Extends M06. ⛔ **This RETRACTS the "measured fmax ∈ (71,83] MHz" claim in M04.**

**CO `061955Z`:** *"so... its a full cycle. Then, we are maybe hitting operable bands, meaning
there could be a band that is correct at timing above 100mhz"* and *"make sure you are
approaching the timing given the architecture we have in the framework and not based on linear
convention."*

## What I had wrong

M04 reported **fmax ∈ (71, 83] MHz** from eight points on a single linear IOPLL ladder. That
number presumes the failure is **monotonic in frequency** — an assumption I never tested and
never labelled. It is false.

⛔ And the linear ladder itself hid the structure. Sweeping only IOPLL/d makes every point a
round MHz number and makes 71.429 look like "71" — when the architecturally meaningful 71 is
**RPLL/15 = 71.110**, a different frequency that happens to be exactly 1/3 of RPLL/5.

## The measurement

| source/div | MHz | out-of-set | missing | `s` | normalize steps | coefficients | verdict |
|---|---:|---:|---:|---:|---:|---|---|
| **RPLL/15** | **71.110** | **0** | **0** | **1** | **30** | **[−1,1]** | **PASS** |
| **RPLL/5** | **213.331** | **1** | 2 | **1** | **30** | **[−1,1]** | near-pass, **CANONICAL** |
| RPLL/7 | 152.379 | 140 | 120 | 21 | 10 | ±32,753 | FAIL — **runaway** |
| IOPLL/7 | 142.857 | 126 | 120 | 12 | 19 | ±32,768 | FAIL — runaway |
| IOPLL/8 | 125.000 | 119 | 119 | 14 | 17 | ±32,767 | FAIL — runaway |
| IOPLL/10 | 100.000 | 119 | 119 | **31** | **0** | ±32,724 | FAIL — total runaway |
| IOPLL/5 | 200.000 | 158 | 120 | — | — | runaway | FAIL |

⇒⇒ **152 MHz IS IN TOTAL RUNAWAY WHILE 213 MHz IS CANONICAL.** A lower frequency failing where a
higher one works **falsifies a monotonic timing wall.** At 213.331 MHz the normalize cascade fires
all 30 times, `s` returns to 1, the coefficients are the canonical `{−1,0,1}`, and 119 of 120
values are correct — at **more than twice** the frequency where the cascade fired zero times.

⚑ `s` is what makes this legible. `s_final = 31 − (normalize steps fired)`, so the column
separates *"the arithmetic ran and stayed on the unit shell"* (s=1, coefficients [−1,1]) from
*"the radius ran away"* (s≫1, coefficients saturating the word). **213 is in the first regime and
152 is in the second.**

## ⛔ WHAT IS **NOT** ESTABLISHED — the tidy story the data refuses

The attractive reading is *"bands track architectural divisors: 5 is the tick pipeline depth, 15
is the fold `C¹⁵ = −I`, 30 is the order."* **The data does not support it.**

```
RPLL/5  = 213.331 MHz  ->  CANONICAL
IOPLL/5 = 200.000 MHz  ->  RUNAWAY
```

Same divisor, different PLL, opposite outcome. And `IOPLL/10 = 100 MHz` — 10 being a multiple of
5 — is the *worst* point measured. So the divisor alone is not the variable, and asserting an
architectural resonance here would be inventing structure to fit a conclusion.

**Candidate explanations, none tested:** the two PLLs differ in jitter and phase noise; 213.331 vs
200.000 is only 6.7% apart yet flips regime, which is hard to get from pure setup margin; the
`golden_norm_full` enable chain is **data-dependent** (`all_even` per lane), so different nodes
need different numbers of steps and the per-node `s` spread is wide at every failing point.

## What stands

1. **Correctness is banded.** Confirmed by a control: RPLL/7 at 152 MHz fails between two good
   points at 71 and 213.
2. **"fmax" is the wrong concept for this machine** and M04's bracket is retracted. There is no
   single boundary to quote.
3. **213.331 MHz is in the good regime** — canonical arithmetic, working normalize, 119/120.
4. **The mechanism of the banding is UNIDENTIFIED.** Saying otherwise would be fabrication.

⇒ NEXT, and all cheap: sweep RPLL/5 ±1 divisor (RPLL/4 = 266.7, RPLL/6 = 177.8) to find the
band's width; re-run RPLL/5 to see whether the single out-of-set value is stable or a glitch; and
**probe `ovf`**, which the design already computes and the ILA still does not capture.
