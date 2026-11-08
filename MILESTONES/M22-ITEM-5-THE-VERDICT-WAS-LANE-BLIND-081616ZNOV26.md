# M22 — ITEM 5. THE VERDICT ARMS WERE LANE-BLIND, AND THE SUITE COULD NOT SEE IT.

Work-order item 5: *"`manip_stack` verdict arms read `r0..r3`, so at `LANES=8` they see only 4
lanes."* Confirmed, fixed, and **gated by a test that fails against the old RTL.**

## 1. ⛔⛔⛔ THREE ARMS, ALL FAILING IN THE **FALSE-PASS** DIRECTION

| arm | rule | at `LANES=8` |
|---|---|---|
| `f1_static` | FIELD 1 has zero DOF, so the only legal state is all-zero | lanes 4–7 non-zero reads as **static** |
| `f2_const` | FIELD 2 must be order 0 | lanes 4–7 non-zero reads as **const** |
| `pair_fieldlive` | the **vacuity guard** | data *only* in lanes 4–7 reads **not live** → abstains → **an unwritten-looking string certifies** |

That last one is the M09-shaped pass this top exists to prevent.

## 2. ⛔⛔ AND THE DEFECT WAS **UNREACHABLE**, NOT MERELY UNFIXED
**Every existing testbench uses `LANES=4`** — where `r0..r3` happens to be *all* the lanes. The
suite was not failing to catch this; it was structurally incapable of reaching it.
⇒ `arch/sim/tb_lanes8.sv` is now **in `run_sim.sh`'s list**, with a comment saying why removing it
makes the defect unreachable again.

## 3. MEASURED AGAINST THE UNFIXED RTL — the test fires
```
HIGH-lane inject (lane 7): live[0][0] = 0 0 0 0 0 0 0 5
FAIL THE DEFECT: FIELD 1 rejects a lane-7 difference: got 1 want 0
FAIL THE DEFECT: string 0 stops certifying:            got 1 want 0
FAIL THE DEFECT: the vacuity guard sees it as written:  got 0 want 1
WINDOW: first rejection at tick 4 after the write
HARNESS CONTROL: FIELD 1 rejects a LOW-lane difference = 0   ok
=== FAIL (3 errors) ===
```
**The window is exactly `LANES-4 = 4` ticks, as predicted before the run.** The advance is
`live[k] <= live[k] + live[k+1]`, so a planted lane walks down one position per tick and the old
arms only notice on arrival at lane 3. **A console write lands inside that window, and a
certificate that is wrong for one tick is wrong.**
⚑ The **harness positive control** (a low-lane injection, rejected by both builds) is what proves
the test detects *lane-blindness* rather than a dead arm.

## 4. ⛔ MY FIRST VERSION OF THE TEST PASSED AGAINST THE UNFIXED RTL
I injected at **lane 4** and then wrote `@(posedge clk); #1;` before sampling — copied from
`tb_stack`, where it is harmless because the value sits in lane 0. That one edge let `live`
**advance**, leaking lane 4 into lane 3, so the old arm rejected correctly and **my test reported
PASS on the broken RTL.**
⇒ **The stimulus was wrong, not the DUT.** `push` already ends on the edge that loads `live`, so
`#1` is the whole delay needed. Fixed by injecting at **lane 7** (longest window) and sampling
with no intervening edge.
⚑ *A fix no test distinguishes is a guess* — and a test that passes before the fix is not a test.
**This is the fourth time this run that my instrument, not the design, was the fault.**

## 5. THE FIX — LANES-GENERIC REDUCTIONS
`r1, r2, r3` are gone. One `always_comb` loop over all `LANES` produces:
`all_zero` (no lane differs) → `f1_static` · `hi_zero` (order 0) → `f2_const` ·
`any_nz` (string written) → `pair_fieldlive`.

⚑ **`MAGPAIR` STILL READS LANE 0 ONLY, DELIBERATELY, AND IS DOCUMENTED AS SUCH.** It carries a
signed φ-exponent and *balance is exponent zero*; it never read `r1..r3` even at `LANES=4`, so it
is **single-lane by construction, not lane-blind.** Whether a magnitude with high-lane content
should still certify is a **semantic** question the work order does not raise, so **it is not
changed here.** Changing it silently would be inventing scope.

## 6. REDUCTION CONTROL + FULL SUITE
```
tb_reset · tb_stack · tb_stack2 · tb_lagcert · tb_magcert · tb_field2 · tb_weld
tb_causal (34 checks) · tb_twobody (21 checks) · tb_lanes8      ALL PASS, 0 errors
all 4 generator-drift gates byte-identical · seam-contribution · orbit-emission identical
extensibility: NPAIR=5 GATED correctly, NPAIR=7 and 8 elaborate with MATCHING NP
=== ALL SIM CHECKS PASS ===
```
**`tb_stack` and `tb_stack2` at `LANES=4` are unchanged** — the fix is a strict generalisation.

## 7. ⛔ ONE MORE INSTRUMENT FAULT, CAUGHT AND FIXED
The window probe printed *"the **unfixed** arms first reject at tick %0d"* — on the fixed RTL it
printed `tick 1` under that label, i.e. **the text asserted which build it was looking at and was
wrong half the time.** Replaced with the measurement plus an explicit gate (`first_reject == 1`).
**A probe whose label claims a build identity is a lie waiting for the other build.**

## 8. SCOPE
Simulation only. **No synthesis, no LUT/FF, no timing, no bitstream, NO SILICON** per standing
order. The LUT delta of the loop-based reduction versus the four hardcoded reads is **NOT
MEASURED.**
