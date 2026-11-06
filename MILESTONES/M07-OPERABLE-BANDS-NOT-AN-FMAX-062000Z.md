> ⛔⛔⛔ **THIS FILE'S HEADLINE IS WRONG AND IS CORRECTED BY §8 BELOW, ADDED `062010Z`.**
> The 213.331 MHz canonical result **DOES NOT REPRODUCE**. Repeated at the identical clock and
> bitstream: **1 CLEAN, 2 RUNAWAY so far.** 213 MHz is **BIMODAL / METASTABLE, not an operable
> band.** Monotonicity is therefore **NOT** falsified, and **M04's fmax bracket STANDS** — my
> retraction of it here was premature, taken from a single run. The body below is left exactly as
> written, per the provenance rule: the wrong call stays readable with the correction attached.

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


---

## 8. `062010Z` — CORRECTION: 213 MHz IS BIMODAL, NOT A BAND

I repeated RPLL/5 at the identical clock and bitstream. It does not reproduce:

| run | out-of-set | `s` | canonical | regime |
|---|---:|---:|---|---|
| 1 | **1** | **1** | **yes** | **CLEAN** |
| 2 | 165 | 11,487 | no | RUNAWAY |
| 3 | 168 | 64,991 | no | RUNAWAY |
| 4 | 163 | 36,071 | no | RUNAWAY |
| 5 | 158 | 27,950 | no | RUNAWAY |
| 6 | 157 | 23,983 | no | RUNAWAY |

⇒ **1 CLEAN in 6 runs — a ~17% clean rate at a fixed clock and bitstream.** The reading I
reported as a finding was the 1-in-6. Had the repeat executed first I would never have called it
a band.

⚑ And run 1's single out-of-set value was **`00000000000000000000000000000000`** — an all-zero
word, i.e. **one dropped sample**. So run 1 was effectively a clean pass, and run 2 at the same
clock was total garbage. The two regimes are not adjacent; they are all-or-nothing.

### What this does to the record

- ⛔ **"Operable bands exist" is NOT established.** One clean run at 213 is a metastable outcome,
  not a band. A band would reproduce.
- ⛔ **Monotonicity is NOT falsified.** 18 points: every point ≤ 71.429 MHz passes, every point
  ≥ 76 MHz fails. The single apparent exception is bimodal. **M04's bracket (71, 83] stands and
  the retraction above is withdrawn.**
- ⚑ **What IS newly established: 213.331 MHz is bimodal — the same clock and bitstream produce
  either a clean result or total runaway.** That is a real and reproducible *property*, and it is
  not something a monotonic setup-margin model predicts either.

### ⛔ MY ERROR, which is the point worth keeping

I wrote in the sweep script, in my own words: *"RPLL/5 is repeated deliberately: its single
out-of-set value must be shown STABLE before it means anything. **One sample is not a
measurement.**"* Then I reported the single-run result to the CO as a confirmed finding — *"you
were right, and it's dramatic"* — **before the repeat came back.**

⇒ I had the correct protocol written down, in the same hour, in the same file, and I did not wait
for it. The failure mode is specific and it is not ignorance: **a result that confirms the
hypothesis I was just handed gets reported faster than one that doesn't.** The frame set the
verdict, in the direction of agreement.

### Untested hypothesis for the bimodality — flagged, not claimed
`golden_machine_p2` starts from a power-up one-shot (`load = ~loaded & ~rst`) that seeds `mem[]`
on the first cycle. At 213 MHz that seed load may race, so the machine sometimes begins from a
good seed and sometimes not — which would produce exactly this all-or-nothing split. **NOT
TESTED.** Testing it means capturing `scans_done`/`ovf`, which the ILA still does not probe.
