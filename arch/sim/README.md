# `manip_stack` — the full six-pair stack, in simulation

**`072349Z NOV 26`** · branch `arch/clock-familial` · run it: `./arch/sim/run_sim.sh`
(exit 0 = all pass; the script prints `NOT MEASURED` rather than a zero if a step could
not be taken — CO order `071430Z`).

⛔ **The first push of this file was stamped `070520Z`, which I took from feel, not from
`date -u`. It was ~17 h off. Corrected here; the wrong stamp stays in the history of commit
`81f6325` because pushes are append-only and a visible correction beats a clean-looking lie.**
I have a standing order about this and knowing the rule was not the fix — the fix is running
`date -u` *before* typing a stamp.

## What this is

The CO's ask, verbatim: *"can you build the stack so we have these 3 field pairs, a
magnitude pair, the full tick and lag implement and a pair we are not going to use for
now? Also, on the manip_console, whatever mechanism that is writing the change into the
desired inject top, make it so adding new width for additional potential injection tops
to manipulate is not a world deconstruction project"* — then *"all the pairs should be
reporting to the manip_console's compute stack."*

`arch/rtl/manip_stack.sv`, `NPAIR = 6`:

| pair | role | kind |
|---|---|---|
| 0 | field 1 — the static scaffold | difference stack, **certified** |
| 1 | field 2 — the tick / step angle | difference stack, **certified** |
| 2 | field 3 — the density wave | difference stack, **certified** |
| 3 | **the magnitude pair** (`MAGPAIR`) | a signed **φ-exponent** — **always live, certifies on ZERO** |
| 4 | **the tick-lag** (`LAGPAIR`) | a **schedule** — a control top, **abstains** |
| 5 | `SPARE = NPAIR-1`, declared and unused | null, **abstains** |

## ⚑⚑⚑ THE MAGNITUDE PAIR — AND THERE IS NO SQUARE ROOT

Re-derived from HIS `machine_init.hex` via his `regenerate_codebook.py`:
`python3 arch/magnitude.py` (exit 2 + `NOT MEASURED` if his artifacts are absent — it never
falls back to a model of mine, which was the M09 defect).

| measured | consequence |
|---|---|
| `na==4 && nb==0` on **120/120** carrier vertices | `rtl/norm_cert.sv`'s premise holds |
| `φⁿ == (F_{n−1}, F_n)` for **all integer n**, negative included | exponent→limbs is a Fibonacci **lookup**; `m → −m` needs no new circuit |
| scaling a vertex by `φᵏ` scales the norm by `φ^(2k)` | **the injected exponent arrives DOUBLED, hence always EVEN** |
| `nb==0 ⟺ m==0` over `m ∈ [−30,30]` | nothing else cancels the φ-lane |
| ⛔ `na==4` **ALIASES at m=1**: `4·φ² = (4,4)` | the a-lane reads "normalized" while the φ-lane does not |

⇒⇒ **THERE IS NO SQUARE ROOT CIRCUIT AND THERE NEVER WAS.** The norm's exponent is `2m`,
always even, so the "root" is an integer halving — i.e. **`m → −m`, an exponent ADD, 0
multiplies, 0 DSP.** I priced a sqrt boundary earlier; that was wrong, and it is the fourth
time I have priced a mechanism the architecture already contains.

⇒⇒ **AND THE VERDICT IS A ZERO-TEST ON THE EXPONENT, NOT A NORM.** `norm_cert.sv` computes
`na = Σ(a²+b²)`, `nb = Σ(2ab+b²)` — 12–16 `W×W` multiplies and two `2W` adder trees **per
node**. Because `nb==0 ⟺ m==0`, the same verdict is a **6-bit zero-compare**.
⛔ Structural claim. **LUT/DSP for `mag_norm.sv` is NOT MEASURED** — no synth has been run.

⛔ **`na==4` ALONE WOULD HAVE PASSED φ².** That is the CO's *"sqrt(phi) when you inject a
magnitude of phi²?"* — φ² is the trap, and it is why `norm_cert` tests both lanes. The φ-lane
is the discriminator. `tb_magcert` test B names it as a control, and planted fault F1 (`ok`
testing `na==4`) is caught by it.

### ⛔⛔ THE DEFECT THIS EXPOSED IN MY OWN VERDICT

Balance for the magnitude **is all-zero**. Under the old rule (`live = stack != 0`) a
*balanced* magnitude went **not-live and ABSTAINED** — so **"the magnitude is normalized" was
indistinguishable from "the magnitude pair was never written,"** which is the one thing this
top exists to say. An M09-shaped pass.

Fixed: **`MAGPAIR` is structurally always live and certifies on zero.** *"There is no 0 in
this machine — 0 defines a state of balance"* is now a gate, not a remark.
⛔ And the vacuity guard had to move: `|pair_live` became a constant 1 once `MAGPAIR` is
always live, so an all-unwritten string would have certified. The guard is now
`|pair_fieldlive`, over the **field pairs only**.

### `mag_norm.sv` — "what to do with the injection"

Exponent in → `(na, nb)` limbs, `ok` (the φ-lane cancelled), **`m_fix = −m`** (the
correction), and **`in_range`**. ⛔ Out-of-domain is **reported, never clamped** — a clamp
would let a huge magnitude read as balanced (planted fault F4).
`arch/rtl/mag_table.vh` is **generated** by `arch/magnitude.py --emit`; the runner fails if it
has drifted (F6). ⛔ `LIMBW = 25` is **measured** — I wrote 24 from arithmetic in my head and
`magnitude.py`'s own check failed it: max |limb| is 5,385,076.

## ⚑⚑⚑ THE ORBITS — RUN BOTH, AND THEY REPRODUCE THE SILICON EXACTLY

`python3 arch/orbits.py` — gated in `run_sim.sh` on every run.

CO: *"what happened to my orbits? can we run both the slot lists and the orbits? I feel like
the orbits is so native it has to be useful."*

**They never left.** `manip_stack` is orbit-indexed end to end: `NTAP = 84` **is** the orbit
count, and there is one difference stack and one lag **per orbit**. What was still
slot-list-based is the **generator** (`analysis/gen_cell6.py`, `SEAM1..SEAM4` as sorted slot
lists).

### Running both — the shipped lists are the ORACLE, not a second opinion

They are on silicon, verified 25,920/25,920 against an RTL-parsed model. If the orbit form
disagrees, **the orbit form is wrong.** Measured:

| seam | hexagons | vs shipped slot list |
|---|---|---|
| SEAM1 | `{0, 19}` | **IDENTICAL** |
| SEAM2 | `{1, 18}` | **IDENTICAL** |
| SEAM3 | `{2, 3}` | **IDENTICAL** |
| SEAM4 | `{4, 5}` | **IDENTICAL** |

⇒⇒ **Every seam is exactly TWO WHOLE C⁵ orbits. ZERO cut, all four.** So this is not a
reinterpretation — **it is an exact refactor.** The slot lists were already orbit-aligned and
simply did not say so, which is precisely why five down-arm rules failed against them with
nothing flagging it.

⚑ **`C⁵` is forced, not chosen.** Control: derive the hexagons from `C⁶` instead and you get
24 orbits of 5, with **all four seams cutting orbits — 48 cuts.**

⚑ **Every hexagon is closed under the antipode `A(n)=119−n` — 20/20.** A hexagon is **three
antipodal pairs**, not six loose slots (e.g. hex 0 `[0,13,32,87,106,119]` pairs as
`(0,119) (13,106) (32,87)`). `A` commutes with `C`, so it must commute with `C⁵`; this is that
fact made visible.

### ⇒ THE PAYOFF: 60% of the carrier has no weld on it

**12 of 20 hexagons = 72 of 120 slots carry NO seam traffic.** Free hexagons `6..17`, all
antipode-closed, so each is usable as a **whole unit**. Seam slots 48 + free 72 = 120, disjoint
and complete. **Twelve whole, natively-addressed orbits available for injection without
touching the weld.**

### ⛔ Why the orbit form is SAFER, not merely tidier — controlled both ways

| | slot list | orbit form |
|---|---|---|
| express a seam that cuts an orbit | **silently accepts it** (2 orbits cut, no objection) | **unrepresentable** — a seam is a pair of orbit *indices*; half an orbit has no name |

⇒ A cut stops being a wrong *value* and becomes **unnameable**. That is the difference between
a convention and a law.

## ⚑⚑⚑ FIELD 2 — FOUR ℤ[φ] LITERALS, AND IT BROKE THE VERDICT I HAD JUST PUSHED

`python3 arch/field2.py` — re-derived off HIS `machine_init.hex` and HIS `tick`.

| loop | Re⟨q,C(q)⟩ exact | step angle |
|---|---|---|
| 0 | `(0,-2)` = -2φ | 72° |
| 1 | `(-2,0)` = -2 | 120° |
| 2 | `(2,-2)` = -2/φ | 144° |
| 3 | `(0,0)` | 180° |

**Constant per loop, exactly, in integer ℤ[φ] — no trig, no table, no DSP.** Four literals in
the source, which is the only way a constant is free.

⛔⛔ **CONTRADICTION WITH MY OWN RECORD: I was carrying "144/120/108/90". Only 120 and 144
reproduce.** 90° and 108° are **absent from all 7,140 pairwise relations** on the 120-vertex
carrier, whose entire spectrum is `{72,120,144,180,216,240,288,360}` (the `360 x 60` being the
60 antipodal pairs — the SU(2) double-cover signature). ⚠ `144/120/108/90` *is* the
interior-angle run of decagon/hexagon/pentagon/square, so it is plausibly a real fact about a
**different object**. It is not the step angle of `C`. **His record is not overwritten — this
is recorded as a disagreement for him to resolve.**

### ⛔⛔⛔ AND IT EXPOSED THREE REAL DEFECTS IN WHAT I HAD ALREADY PUSHED

**1. `lin` was never the lineage identity.** I shipped
`lin = ((r1-r0)==r2) && ((r2-r1)==r3)`. **Measured: it rejects 12 of 12 ticks of a
proven-correct cubic stack, and rejects every non-zero constant** — i.e. exactly what field 2
carries. There is **no constraint among the four lanes at one instant**; any four numbers are
a valid cubic. The identity is **temporal**: `next(x_k) = x_k + x_{k+1}`. `lin` is deleted.

**2. The stacks never advanced at all.** "Difference stack" was storage with a wrong checksum
on it. The advance is now implemented, and verified **at the boundary**: load `(0,1,6,6)`, run
the tick, lane 0 reproduces **n^3** — control fires (perturb `d3` -> diverges at term 3).
⛔ Deliberately *not* verified by registering a previous copy and checking
`next == prev[k]+prev[k+1]`: that compares my adder to itself, inside the box that is the
suspect.

**3. `dip` cannot be a per-instant arm.** A per-instant arm must be a **fixed point** of the
advance, and **only the zero and the constant are**. `(5,-5,0,0)` becomes `(0,-5,0,0)` after
one tick, so a dipole arm certifies for exactly one cycle then vetoes forever. The dipole is a
relation on the **residual at the taps** (`rtl/dipole_cert.sv`, `arch/rtl/residual_taps.sv`) —
it was never a property of a stack at an instant.

### ⇒ FOUR KINDS OF PAIR. Every verdict bug in this module has been the same bug.

| pair | kind | cert |
|---|---|---|
| 0 `FLD1` | static scaffold, **zero DOF** | all lanes zero — any difference is illegal |
| 1 `FLD2` | the step angle, **constant per loop** | order-0 **and** a measured ℤ[φ] literal |
| 2 `FLD3` | the focus **schedule** | abstains; its content drives the gate |
| 3 `MAG` | a signed φ-**exponent** | balance **is** zero |
| 4 `LAG` | a **schedule** | abstains |
| 5 `SPARE` | null | abstains |

⛔⛔ **AND THE VACUITY GUARD IS RETIRED ON PURPOSE.** An unwritten string is the **static
state**, and the static geometry is **valid**: field 1 zero, field 2 at loop 3's literal
`(0,0)`, magnitude balanced. **It must certify** — *"0 defines a state of balance."*
⇒ **The consequence for testing is the whole point: a control can no longer be an ABSENCE.
Every control is now an INJECTION THAT BREAKS A LAW.**

## The six testbenches, and what each one actually covers

`tb_stack` (13 checks) — the shift-chain write port and the extensibility claim.
⛔ **It passed all four negative controls below.** It does not touch the lag, the focus
gate or the certify path, and listing it as evidence for those would be false.

`tb_stack2` (5 checks) — field 3's gate and the lag's scheduling.
 * **A: the focus gate is exactly 14 of 30 windows** over 30 ticks — matches the
   independently measured focus-shell schedule (entropy exactly 0 or 2 bits).
 * **B: a lag of 9 schedules the read at `h180 == 9`.**
 * **C (control): the lag moved to 21, and the window moved with it to 21.**
 * **D (control): a lag of 1 — not a focus phase — never fires.** Field 3 vetoes it.

`tb_lagcert` (3 checks) — the certify path, which `tb_stack2` cannot see because it
samples `due` (the schedule) and `due` does not depend on `cert`.
 * `due[0]` fires **3 times in 600 ticks**: `h180 == 9` recurs every 180, `600/180 = 3.33`.
 * **`cert[0]` survives at the due tick** — the lag pair must not veto it.
 * the latch arms.

`tb_reset` (7 checks) — **a one-cycle reset must not leave X in the verdict.** It exists
because a planted fault passed: every other testbench holds `!go` for four cycles, by which
time the chain has settled, so the X survived exactly one edge and nothing sampled it.
⛔ **A reset length is a test parameter, not a detail.**

`tb_field2` (7 checks) — the advance at the boundary (n^3 + a divergence control), and field
2's literals: a constant is a fixed point; a non-literal step is rejected; a literal at the
wrong *order* is rejected.

`tb_magcert` (17 checks) — the magnitude, exhaustively.
 * **A: all 31 exponents in `[−15,15]`**, limbs checked against **repeated ℤ[φ]
   multiplication inside the testbench** — the definition of `φⁿ`, not a second lookup.
   Comparing the RTL to the file that generated it would prove only that the copy happened.
 * **B: the φ² trap.** `m=1` → `na=4` (looks normalized), `nb=4`, `ok=0`.
 * **C: out of domain** → `in_range=0` **and** `ok=0`.
 * **D/E/F in `manip_stack`:** magnitude balanced → live, certifies, string certifies;
   inject exponent 1 → **the magnitude vetoes the string**; renormalize → it recovers.

## ⛔ Eighteen planted faults — and TWO passed first, which is why two testbenches exist

An audit that can pass dirty is not an audit. Each fault was planted in
`arch/rtl/manip_stack.sv`, the committed runner was run from repo paths, and the file was
restored (0 `PLANTED` markers remaining, clean run back to `=== ALL SIM CHECKS PASS ===`).

| planted fault | caught by | rc |
|---|---|---|
| off-by-one in the lag compare | `tb_stack2` B + C | 1 |
| field 3's focus gate removed | `tb_stack2` D | 1 |
| the lag pair certified like a field pair | `tb_lagcert` | 1 |
| the `NPAIR` elaboration gate deleted | the extensibility check | 1 |
| **F1** `ok` tests `na==4` instead of `nb==0` — the alias bug | `tb_magcert` A + B | 1 |
| **F2** the magnitude certifies on the difference arm | `tb_magcert` F | 1 |
| **F3** the magnitude is not always live | `tb_stack` NEG + `tb_magcert` D | 1 |
| **F4** out-of-domain clamps instead of reporting | `tb_magcert` C | 1 |
| **F5** the table index off by one | `tb_magcert` A + B (5 checks) | 1 |
| **F6** `mag_table.vh` hand-edited away from its generator | the drift gate + `tb_magcert` A | 1 |
| **F7** the advance uses `x_k + x_{k+2}` | `tb_field2` A + B | 1 |
| **F8** field 1 accepts a non-zero difference | `tb_stack` | 1 |
| **F9** field 2's literal check removed | `tb_stack` | 1 |
| **F10** field 2's order-0 check removed | `tb_field2` E | 1 |
| **F11** `live` sourced from the clearing chain at `!go` | ⛔ **passed first** -> `tb_reset` | 1 |
| **F12** the lag and field 3 allowed to advance | ⛔ **passed first** -> `tb_stack2` E | 1 |

⛔⛔ **F11 AND F12 BOTH PASSED THE FIRST TIME I PLANTED THEM, AND THAT IS THE MOST USEFUL
RESULT IN THIS FILE.** F12 was invisible because a lag written as a single value is `(9,0,0,0)`
— a **fixed point**, so it cannot drift; only a lag carrying a non-zero derivative lane can
see it, and that is reachable in practice because the console writes a **frame**, so a
neighbour's lanes spill into the lag's. F11 was invisible because of reset length.
**A fix no test distinguishes is a guess, so each got a test that distinguishes it: the lag
now drifts 9 -> 154 over 400 ticks without the exclusion, and a one-cycle reset shows the X.**

| **O1** hexagons derived from `C⁶` instead of `C⁵` | `orbits.py` (6 checks fail, 48 seam cuts) | 1 |
| **O2** `orbit_table.vh` hand-edited away from its generator | the drift gate | 1 |

## Extensibility — measured, because my own claim failed its own test once

`NPAIR = 7, 8, 10` elaborate; `+1 LUT` per added pair. **Adding an injection top is
`NPAIR+1` and nothing else** — the write port is a shift chain, so there is no decoder to
grow. (An address would cost 117×: measured 99,476 LUT for a 4,320-way decode vs 588 for
elaborated ports.)

⛔ `NPAIR < 6` is now an **elaboration `$error`**. It used to elaborate *silently* with
`LAGPAIR == SPARE == 4`. Harmless in effect — both abstain — but a silent degenerate
config is exactly how M09 happened. It is declared now, not discovered.

## ⛔ Three mistakes this cost, all mine, all in the testbench

1. **I chose lag values that can never fire.** The focus set mod 30 is
   `{0,3,5,6,9,10,12,15,18,20,21,24,25,27}`; I tested 7 and 23. Test A had printed the
   schedule one test earlier and I did not check my own inputs against it. B, C and D were
   all testing the same thing — "a non-focus lag never fires" — and only D said so.
2. **I sampled a registered latch and read the phase one cycle late** (lag 9 → 10, lag 21
   → 22, both +1). `seen` is registered; `due` is the schedule.
3. **I sampled `|due` across all 84 strings.** The 83 unwritten ones have lag 0 — which is
   itself a focus phase — so the aggregate fired at `h180 == 0` every time and masked the
   one string under test. Probe `due[0]`, not the OR.

⇒ **All three failures were my instrument, not the design.** Writing that down because the
standing order is that my instrument is the suspect first.

## ⛔ What is NOT claimed here

* **No synthesis, no route, no bitstream, no silicon, no power for `manip_stack`.** This is
  behavioural simulation only. The FF ratio 1.006 and `+1 LUT`/pair are from earlier
  synth runs on the same RTL lineage, not from a route of this file.
* Field 2's and field 3's *content* and the magnitude pair are chains that **report**, but
  the verdict does not yet exercise their semantics. They certify on the dipole/lineage
  arms like any difference stack; what they should *contain* is not settled.
* The generator still works on **slot lists, not orbits**. Seams are whole hexagons
  (`C⁵` orbits, order 6); the 36-plate arm has 84 disjoint orbits, census `{30:72, 180:12}`.
