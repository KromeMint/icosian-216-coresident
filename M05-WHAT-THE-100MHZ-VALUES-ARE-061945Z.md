# M05 — WHAT THE 100 MHz VALUES ACTUALLY ARE

**Stamped `061945Z NOV 26`** · raw data: `reports/v02/scan15_100MHz_THE_120_VALUES.txt`

## Why this exists

I called the out-of-set values at 100 MHz "arbitrary integers." The CO's correction: *"I want
those values that you are calling arbitrary integers, because there is nothing arbitrary in this
architecture."* He also offered two alternative readings — that we might not be **sampling**
correctly at that speed, or that the math might be behaving as **sheets** even though we are not
declaring sheets. Both are testable. Both were tested.

⛔ **My original error was not the conclusion — it was reaching it without looking.** I declared
breakage from set non-membership alone and never examined the values, never tested determinism,
and never checked whether the probe path or the datapath was at fault.

## The tests

| test | result | what it rules out |
|---|---|---|
| exact repeat period | **120** — every node yields the same word every pass | **metastability.** Random per-sample noise cannot be periodic. |
| closed under negation | 0/120 | a valid orbit must be: `C¹⁵ = −I` |
| closed under `C(q)=g₅·q·g₆` (16-bit wrap) | 0/120 | the tick orbit of a corrupted seed |
| consecutive samples one tick apart | 0/119 | a phase/rotation offset |
| gcd over all 960 coefficients | **1** | a scaled copy, un-normalised products, a sheet at another radius |
| golden quaternion norms | arbitrary 31-bit values, not `{−1,1,4}` | any unit icosian. **The norm is the invariant** — a sheet or a sampling-phase error preserves it. |

### The discriminating experiment — compute vs readout
`rd_q` and `rd_s` are **pure combinational `assign` from `mem[]`** (`golden_machine_p2.sv:48–52`),
addressed by `rd_idx * 9` into a 1,080-word array. That is a large unregistered mux cone, and it
is exactly the path that would fail first — so "not sampling correctly" was a live structural
hypothesis, not a guess.

**Test:** run the 15 scans at 100 MHz, then **drop the clock to 25 MHz and capture without
reprogramming.** `mem[]` is static once `done` asserts, so a readout-only fault must disappear.

```
RAN at 100 MHz -> READ at 25 MHz : distinct 120, out-of-set 119, missing 119  -- STILL FAILS
```

⇒ **The corruption is in `mem[]`.** The tick pipeline genuinely computed wrong values at 100 MHz.
The readout hypothesis is **rejected by experiment.**

## The verdict, stated precisely

The values are **deterministic** (exactly periodic, period 120) and **carry none of the
architecture's invariants** (no norm, no negation closure, no tick closure, no common scale).

⇒ That combination is the signature of a **setup-timing violation in an in-place iteration**: a
path misses its deadline and delivers the same wrong value every pass — deterministic because the
delay is deterministic — and since `golden_machine` iterates over `mem[]` in place for 15 scans,
one bad intermediate is then carried through the golden recurrence fourteen more times.

⇒ **The CO is right that nothing in this architecture is arbitrary, and that is exactly why these
are not the architecture's values.** The determinism here belongs to a slow adder, not to the
group. There is no structure in them to recover, and that absence is itself the measurement: it
is what distinguishes a timing failure from a sheet.

⚑ **KEEP THIS AS THE TEMPLATE.** When silicon returns unexpected values, the order is:
1. **Is it deterministic?** (periodicity) — separates noise from mechanism.
2. **Does it preserve the invariant?** (golden norm ∈ {−1,1,4}) — separates "different member of
   the algebra" from "not in the algebra."
3. **Is it closed under the group ops?** — separates a sheet/phase/scale from corruption.
4. **Run fast, read slow** — separates a compute fault from a readout fault.
⛔ Never substitute "out-of-set" for any of these four. Out-of-set is a symptom, not a diagnosis.
