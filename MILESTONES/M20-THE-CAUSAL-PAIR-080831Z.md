# M20 — THE CAUSAL / FAN-OUT PAIR. The SPARE slot is now a field.

`080831Z NOV 26` · appends to M19 · deletes nothing

---

## 0. WHOSE IDEA THIS IS, AND THE TWO SENTENCES THAT SHAPED IT

CO `080800Z`:

> *"The tick, it is literally the first injection. If you look at the start of our machine, what
> we are doing is beginning at step 1 like it is a real step 1 from a previously static state.
> But, that isn't the real nature of our model. The tick happens for the first node, that then
> updates the next adjacent nodes, and those nodes have their first tick while the first node has
> its second, and so on. Its a fan out... I think we are taking a static state and advancing each
> node simul each tick. That has use, I think we keep that, what we have, but I say we add a
> static and inject pair for that causal permutative or causal disruptive permutation
> topography."*

**His premise is correct and it was confirmed by reading, not by a test.** The RTL update is
`always_ff @(posedge clk) if (enable) sq <= ov;` — one edge, the whole state vector. Every node
advances simultaneously.

CO `080815Z`, and **it changed the design**:

> *"with my clock family, having a global clock gives every node a global tick reference
> regardless of the local holonomy depth."*

⛔ **I had written the causal index as `max(0, t − depth)` — an ACTIVATION DELAY, with a "this node
has not started yet" state. THERE IS NO SUCH STATE.** `manip_stack.sv`'s own header says it:
*"One counter; every familial clock is `t mod N`."* **Depth is a PHASE OFFSET inside the family.**

⇒ `causal_phase = (t − depth) mod NC`. The design lost **four** things that were all mine: the
activation gate, the comparator against depth, the first-revolution special case, and the clamp.

⛔⛔ **AND THE CLAMP HAD FAKED A MEASUREMENT.** I reported the collision count ramping
`0 → 1 → 13 → 35 → 31 → 32` over `t` and read it as structure. **That ramp was my clamp.**
Unclamped it is **CONSTANT at 32**, which is what a time-invariant phase offset must give.

---

## 1. WHAT IS MEASURED — `arch/causal.py`, 15 claims, all off HIS `machine_init.hex`

```
adjacency                  : 12-REGULAR, 120 nodes
BFS depth profile          : 1-12-32-42-32-1    sum 120    diameter 5
peak layer                 : 42 at depth 3, strictly interior -- a wavefront, not a flat fill
```

⛔ **It is NOT the 9-shell latitude ladder `1-12-20-12-30-12-20-12-1`.** I predicted that, from my
own record, and it is a **different object about the same carrier**: BFS depth **merges the
inner-product shells pairwise and offset**, which is also why the profile is not palindromic.

### 1.1 The static arm is free — a decode, not a table

```
 Re(q) limbs   count   depth        Re(q) limbs   count   depth
     ( 2, 0)       1       0            ( 1,-1)      12       3
     ( 0, 1)      12       1            (-1, 0)      20       4
     ( 1, 0)      20       2            ( 0,-1)      12       4
     (-1, 1)      12       2            (-2, 0)       1       5
     ( 0, 0)      30       3  <- the belt
```

**Depth from the identity is a function of `Re(q)` ALONE** — nine legal real-limb pairs decoding
to six depths, on a field the node already carries. **No ROM, no table, no address.**
And **`depth(n) == depth_I(seed⁻¹ · n)` on 120 OF 120 SEEDS**, so an arbitrary injection site is
**one `golden_mul_cp` by an elaboration constant** and then the same decode.

### 1.2 ⇒⇒ THE CERTIFICATE AND THE CONTROL

**`depth(seed) == 0`**, so the seed's causal phase **is** `t mod NC` at every tick, forever.
Agreement at the seed is a **positive control that costs nothing and cannot be vacuous** — it is
the one place the two arms must agree, so a dead comparator shows up immediately. The two-sided
form is stronger: at depth 0 they **must** agree, at depth ≠ 0 they **must** differ, because a
nonzero offset mod 30 is never zero for depth in 1..5.

### 1.3 ⛔⛔⛔ IT IS NOT A BIJECTION ⇒ THE PAIR IS READ-ONLY

`manip_stack.sv`'s LAG section warned me **in advance**, verbatim:
`// PER ORBIT (per-node lags break the bijection: 1 collision measured).`
The causal lag is **per node**, and depth is **not** constant on a C-orbit — **orbit 0 alone spans
all six depths** — so per-orbit coarsening cannot rescue it without erasing the wavefront that is
the entire point.

**MEASURED: 32 OF 120 NODES COLLIDE, at every one of the 30 phases.**

⇒ **IF THIS PAIR'S OUTPUT IS EVER WIRED INTO THE TICK PATH IT SILENTLY DESTROYS STATE.** That is
a hard constraint. The module emits a phase index and a verdict and **nothing a carrier could
latch**, and the RTL `$error`s at elaboration if `CAUSAL_COLL` ever regenerates to 0 — a field
that became safe to feed back is a design change and must not be inherited silently.

### 1.4 What entitles it to its own pair

```
all 30 x 6 (global phase, local depth) combinations occur : 180 of 180
the tick is NOT an adjacency step                         : 0 of 120 land on a neighbour
  <n,C(n)> in {-0.809, -0.5, -0.309, 0}   vs adjacency at +0.809
```

**A product structure, not a sequence.** The global phase and the local holonomy depth are
independent, which is the *"the holonomies are independent"* condition verbatim — the existing
rule for when a field earns a pair.

---

## 2. COST — with the delta's own control

| | LUT | FF | DSP | BRAM | SRL | fmax |
|---|---|---|---|---|---|---|
| `causal_pair` standalone | **52** | 0 | 0 | 0 | 0 | combinational, no clocked path |
| `manip_stack` **PRE**-causal (committed HEAD, same flow/session) | 13,537 | 19,579 | 0 | 0 | 0 | 298.775 MHz |
| `manip_stack` **WITH** causal | **13,472** | 19,620 | 0 | 0 | 0 | **298.775 MHz** |
| **delta** | **−65** | **+41** | 0 | 0 | 0 | **unchanged** |

⚑ **The control reproduced the recorded `080243Z` baseline EXACTLY** (13,537 / 19,579 / WNS 6.653 /
298.775) in the same Vivado session, which is what makes the delta attributable rather than a
cross-session comparison. DSP cross-checked 0 by two instruments on all three runs.

**It costs negative LUT** because excluding `CAUSAL` from the difference advance removes 84 strings
× 3 eight-bit adders, which exceeds the 52-LUT decode: **the pair replaces adders with a decode.**

⛔ **The +41 FF (0.21%) is NOT EXPLAINED.** Recorded, not rationalised.

---

## 3. ⛔ FOUR OF MY OWN ERRORS IN THE BUILD, THREE OF THEM IN INSTRUMENTS

1. **A PASS line containing the failure token.** `tb_causal` printed
   `=== PASS tb_causal: 34 checks, 0 FAILED` and `run_sim.sh` matched `case "$v" in *FAIL*)`.
   **Every generator and all eight testbenches green, and the suite said `SIM CHECKS FAILED`.**
   ⇒ *An audit that can fail clean is the same defect class as one that can pass dirty.* The
   matcher is now anchored on `=== PASS` / `=== FAIL` with an explicit `NOT MEASURED` for
   anything unparseable.
2. **A trace that relocated the script.** I copied `run_sim.sh` to `/dev/shm` to instrument it;
   it resolves generators via `$here/..`, so every generator path broke and the trace measured
   my copy. **My instrument was the suspect.**
3. **A trace that hoisted its own probe out of the branch.** Inserting `echo` after `fail=1`
   inside a one-line `case ...;; esac` put it *outside* the branch, so it fired unconditionally
   and implicated eight innocent checks.
4. **A width cleanup that broke the build.** `(expr)[PW-1:0]` is illegal SV. Transient, fixed;
   the final module has **0 errors and 0 width warnings**. Chasing the warnings was net-positive
   but cost two cycles, and the CO asked directly whether I had broken it doing so. Partly yes.

## 3.1 ⇒ AND THREE REAL DEFECTS THE SUITE CAUGHT, TWO IN THE HARNESS ITSELF

* ⛔⛔ **THE EXTENSIBILITY GATE WAS REPLAYING A STALE SNAPSHOT AND REPORTING IT AS CURRENT.**
  With elaboration failing, `xsim x_5` replayed a snapshot from an earlier suite run and printed
  `ELAB_OK NP=8` for the `NPAIR=5` case. It failed *safe* that time — but the same path could
  report a stale **PASS**. Now: the snapshot directory is removed before each run **and** the
  reported `NP` must match the requested `N`.
* ⛔⛔ **AN UNWRITTEN CAUSAL PAIR READ AS A LEGAL OBSERVATION.** I first wrote
  `pair_used[CAUSAL] = cz_legal`. `Re=(0,0)` **is** a legal carrier shell — the belt, depth 3 — so
  *"the observed node is on the belt"* was indistinguishable from *"nobody wrote an observation."*
  That is the M09 shape, and this file already carries the rule **"A CONTROL CAN NO LONGER BE AN
  ABSENCE."** ⇒ **Lane 2 is the arm and it carries the expected depth BIASED BY ONE**, so zero
  cannot spell a legal claim: unwritten ⇒ abstain (restoring the old invariant exactly), written
  ⇒ the claim is **checked**, the decode's depth must equal what the console declared.
* ⛔⛔ **I ADDED SEVEN OUTPUT PORTS AND BROKE `tb_stack` AND `tb_stack2` OUTRIGHT.** Both
  instantiate with `.*`, so a new port is an undeclared signal in the testbench — precisely the
  *"world deconstruction project"* the CO ruled out, and this module's header claims *"ADDING A
  PAIR IS `NPAIR+1`. Nothing else changes."* **My own extensibility claim failed its own test for
  the second time in this file.** ⇒ The verdict channel already existed: `pair_ok[]` /
  `pair_used[]`, one bit per pair. **Zero new ports.** The phase indices stay internal and the
  testbench reaches them hierarchically, exactly as `lag_d_probe` already does.

---

## 4. THE CONTROL THAT MAKES THE TESTBENCH WORTH HAVING

`arch/sim/tb_causal.sv`, 34 checks. **The decisive vector is `depth=1` at `t=0`:** a clamped
design reads `causal_phase = 0` and *agrees* with the synchronous arm; the correct phase-offset
design reads **29** and does not.

**Planted the clamped version I almost built. It COMPILES — 0 errors — and fails 9 of 34 checks**,
including that vector. A fault that cannot compile proves nothing; this one is the real design I
was one message away from shipping.

Expected phase values are **hardcoded from `arch/causal.py`**, not recomputed in the testbench — a
TB that computes `(t−depth) mod 30` to check `(t−depth) mod 30` is checking my adder against
itself inside the box that is the suspect.

Also checked: all nine shells decode correctly · an **illegal** `Re` pair must not read as the
seed (a decode defaulting to 0 makes garbage look like the one node the control depends on) ·
the belt agrees at **zero** of 30 phases · no X with `go` low.

---

## 5. GATES — `./arch/sim/run_sim.sh` → `=== ALL SIM CHECKS PASS ===`

```
5 generators      magnitude · field2 · orbits · weld · causal        all PASS
5 drift gates     every emitted .vh byte-identical to its generator
2 structural      seam_contrib · orbit_emit (identical to the shipped path)
8 testbenches     tb_reset tb_stack tb_stack2 tb_lagcert tb_magcert tb_field2 tb_weld tb_causal
extensibility     NPAIR=5 GATED (correct) · 7 and 8 elaborate, NP verified to match the request
```

## 6. ⛔ NOT CLAIMED

* **No place-and-route, no bitstream, no silicon, no power** for the causal pair. OOC synth only.
* ⛔ **THIS BULLET WAS WRONG AND IS CORRECTED BELOW IN §7.** It read: *"the causal field's own
  holonomy closure is NOT MEASURED. The synchronous arm closes at 30; with per-node offsets the
  return condition is not obviously 30."* **Half of that I should have resolved by thinking, not
  by listing it as open.** See §7, added `080845Z`.
* The **+41 FF** is unexplained.
* The seed is currently the **identity**. An arbitrary seed is measured to be one group multiply
  away (120/120) but **that multiply is not instantiated.**
* The 32-collision figure is for the **120-node carrier**. The stack is per-orbit at `NTAP=84` on
  4,320 nodes; the causal field's behaviour at that granularity is **NOT MEASURED.**


---

# 7. HOLONOMY CLOSURE — MEASURED `080845Z`, AND §6's BULLET WAS HALF WRONG

`arch/causal_holonomy.py`, `arch/causal_fold_test.py`. Raw in `reports/v04/`.

## 7.1 ⛔ THE READ'S PERIOD IS 30, TRIVIALLY. I SHOULD NOT HAVE CALLED IT OPEN.

The offset is **constant per node**, so `R_t(n) = C^((t−depth(n)) mod 30)(n)` satisfies
`R_(t+30) ≡ R_t` identically. Measured minimal period: **30**. It inherits `ord(C)` and there was
never anything to discover. **Listing it as "the next thing to measure" was padding an
open-questions list with something an argument settles** — the opposite failure from asserting
without measuring, and worth naming as its own kind.

## 7.2 THE STEP IS THE REAL STRUCTURE

`G(n) = C^(1−depth(n))(n)` — "advance one global tick in the causal frame". G is **not**
injective (88 distinct images of 120), so iterating it shrinks the image:

```
|image of G^k|, k=1..20 : 88 68 60 56 52 49 46 43 40 38 36 34 32 30 28 27 27 27 27 27
EVENTUAL IMAGE          : 27 of 120 = 22.5%, first reached at k=16
G on the eventual image : a BIJECTION, cycle type {1: 12, 15: 1}, order 15
```

⛔ **The 12 fixed points are TRIVIAL BY CONSTRUCTION and are not a finding.** They are exactly
the depth-1 nodes, and depth 1 gives exponent `1−1 = 0`, the identity. Verified: the fixed-point
set **equals** the depth-1 set. Only the single 15-cycle is a result.

## 7.3 ⛔⛔ THE 15 IS **NOT** THE FOLD — tested because `ord(C)=30` and `C¹⁵ = −I`

My own ruling on a structurally identical case applies: *"coincidence until measured, and it is
NOT measured. Do not build on it."* So it was measured.

```
G on the cycle == C^m for a single m?      NO   (m in {} -- no such m)
exponents G actually applies there         {27: 3, 28: 9, 29: 3}   -- THREE different ones
POSITIVE CONTROL: C^15(n) == antipode(n)   TRUE on all 120   <- the test was live
G^15 on the eventual image                 the IDENTITY, not the antipode
G^15 == antipode anywhere on the cycle?    NO
```

⇒ **The order 15 is a property of how the depth offsets COMPOSE. It is not an appearance of
`C¹⁵ = −I`.** The fold control firing is what makes that a conclusion rather than a shrug.

## 7.4 ⚑ WHAT DID SURVIVE: THE CYCLE IS HALF OF ONE C-ORBIT

```
overlap of the 15-cycle with the four C-orbits : [0, 0, 0, 15]
contained in a single C-orbit                  : YES  -- 15 of its 30 nodes, exactly half
cycle depths                                   : {2: 3, 3: 9, 4: 3}
eventual-image depths                          : {1: 12, 2: 3, 3: 9, 4: 3}
nodes outside it (93)                          : {0: 1, 2: 29, 3: 33, 4: 29, 5: 1}
```

The causal step's eventual image sits **inside one C-orbit and takes exactly half of it** — and
that orbit is the one measured earlier to span depths 2..4 only. **That is a real measurement
and it is the one thing here worth following.**

## 7.5 ⛔ AND WHAT NONE OF §7 LICENSES

**The pair as built does not iterate G.** It is a read-only comparison at the shared global `t`,
which is exactly why the 32 collisions are harmless in it. Every number in §7 describes a
dynamics **the design deliberately does not run**, and they are the quantitative reason it must
not. Do not quote §7 as a property of the causal pair; it is a property of a hypothetical in
which the pair drove the carrier.

**Still open after §7:** the behaviour at `NTAP=84` on 4,320 nodes (§6), the uninstantiated
group multiply for an arbitrary seed (§6), the unexplained **+41 FF** (§2), and whether the
half-orbit containment in §7.4 generalises.
