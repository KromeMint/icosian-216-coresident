# THE 216-PLATE ICOSIAN MACHINE — ARCHITECTURE AND BENCHMARKS

**Compiled** `061100Z NOV 26` by AIO HAILO · for the CO and Jip (HCN Engineering)
**Part** AMD Kria KV260 / `xck26-sfvc784-2LV-c` · **Toolchain** Vivado v2026.1 · Verilator 5.020 · Icarus 12.0
**Sources** `icosian-lattice-computer @ 80456ee` · `fib-icosian-architecture @ ab3536f`

> **READING RULE.** Every number below is tagged **MEASURED** (a tool produced it),
> **MODEL** (exact arithmetic, no tool), or **NOT MEASURED**. Nothing is an estimate
> presented as a measurement. Where a figure is synthesis-only it says so, because
> post-route has collapsed a synth number by 2x on this project before.

---

## PART 1 — WHAT THE MACHINE IS

### 1.1 The carrier

120 unit icosians — the vertices of the 600-cell, the binary icosahedral group 2I, the
double cover of the icosahedral rotation group. Each vertex is a quaternion whose four
components lie in the golden ring **ℤ[φ]**, `φ² = φ + 1`.

**MEASURED, exhaustively:** all 960 golden coefficients across the 120 vertices take
exactly **five values — `{−2, −1, 0, 1, 2}`**. Three bits signed. Every pairwise product
of coefficients is one of **seven** values. This is not a convenience of the chosen
basis: it is the φ-scale of the ring, and it is why the magnitude alphabet runs φ/2
through 2φ.

### 1.2 The tick

`C(q) = g₅ · q · g₆` — a two-sided multiplication by fixed unit icosians.

```
MEASURED (make check-generated, make rtl-test):
  order 30 exactly              C^30 = I
  C^15 = -I                     the fold; C^15(n) = 119 - n, 120/120
  4 disjoint cycles of 30       the carrier loops
  bijection                     perm unique = 120
```

**The tick is wires.** Permuting 7-bit vertex indices *is* exact ℤ[φ] quaternion
multiplication, because 2I is closed under multiplication. **MEASURED: Logic Levels 0
post-route on the 216-plate label engine — flip-flop to flip-flop through routing only,
93% wire.** That is group closure appearing as a fabric fact, not an optimisation.

### 1.3 Two graphs on the same 120 vertices

```
MEASURED:
  TICK graph       4 disjoint 30-cycles           the CLOCK -- transport
  ADJACENCY graph  12-regular, 720 edges          radial spread
                   BFS shells 1,12,32,42,32,1     causal depth 5
  shared edges between the two graphs: 0
```

Adjacency is derived exactly from the overlap alphabet: the `(0,2)` magnitude class has
**1,440 members over 14,400 ordered pairs = 12 per node**, and that *is* the 12-regular
adjacency. Conflating these two graphs is the single most expensive error available here;
transport is the tick, information spread is adjacency, and they share no edge.

### 1.4 Information: string quaternions by pointer, at zero per-node cost

**The 7-bit label at a node IS the index of one of the 120 unit icosians.** The quaternion
table — `machine_init.hex`, 120 entries × 9 words — is **one shared ROM for the whole
machine**, not a copy per node.

```
216-plate budget, MEASURED against the part:
  label state       25,920 nodes x 7 bits   = 181,440 FF   77.5% of 234,240
  quaternion table  120 x 9 words           = 17,280 bits of SHARED ROM
  headroom                                     52,800 FF   22.5%
```

**This is the point that was costing us.** Treating the quaternion as *per-node state*
puts the build 117%–1671% over the part depending on width. Treating it as a *pointer into
a shared table* leaves 22.5% free. `golden_cell6.sv`'s own header states it: *"moving a
7-bit vertex index IS multiplying. 0 LUT is GROUP CLOSURE, not a shortcut."*

### 1.5 Golden arithmetic — why it is free, and exactly where it is not

```
  phi-step            (a,b) -> (b, a+b)        ONE ADD. This IS multiplication by phi.
  inverse step        (a,b) -> (b-a, a)        one subtract
  golden multiply     (a,b)(c,d) = (ac+bd, ad+bc+bd)
                      with (c,d) a MODULE PARAMETER and coefficients 0/+-1, every
                      product folds at elaboration to a wire or a negate
  golden add          componentwise -- no carry between the phi lanes
  compare             a RESIDUAL: (y-x).is_zero(). Not a comparator.
  integer multiply    a Zeckendorf phi-power shell-set: x7 = shells [5,2] = TWO ADDS
  normalisation       shift all 8 lanes when all even, decrement the dyadic scale
                      "carrying is NORMALISATION, not arithmetic"
```

**MEASURED, the whole trade in one table:**

```
  fib_step_fwd   (multiply by phi,   parameter)     44 LUT ·  65 FF ·  0 DSP
  fib_step_inv   (multiply by phi^-1, parameter)   122 LUT ·  65 FF ·  0 DSP
  gen_mul_ctl    (general, BOTH operands runtime)  341 LUT ·  65 FF · 16 DSP   <- the control
  golden_tick_const W=16                         3,274 LUT ·   0 FF ·  0 DSP
  golden_machine_const W=16                     12,863 LUT · 17,404 FF · 0 DSP
```

**The single discriminator is where the constant lives.** A parameter literal folds at
elaboration; the same mathematical constant drawn from a `case` on a runtime index
infers a multiplier. Measured both ways on this project:

```
  util_fold_constfold     973 LUT · 92 CARRY8 ·  0 DSP
  util_fold_variable      760 LUT · 82 CARRY8 · 64 DSP     -> 64->0 costs +213 LUT
  util_magconst_0         208 LUT ·              0 DSP
  util_mag_dialable     1,108 LUT ·             48 DSP     -> 48->0 AND 1,108->208 LUT
```

A runtime *operand* costs 64 DSP; a runtime *index* costs 48 DSP. The const-folded form
is sometimes **more** LUTs — the multiply does not vanish, it relocates into logic.

---

## PART 2 — THE 216 STRUCTURE

### 2.1 The order law

```
  order = 30 * N / gcd(6, N)        per combining level
  order stays 30  <=>  N divides 6
```

MEASURED against Lt. Tally's independent September model, all eight rows agreeing:

```
  N      1   2   3    4    5   6    7    8
  order 30  30  30   60  150  30  210  120
```

**216 = 2³·3³, so 64 distinct factorings keep order 30** — every factoring into parts
from `{2,3,6}`. But **36 is never a valid level, because 36 ∤ 6.**

### 2.2 The seam edge sets

A seam is **only a choice of destination index.** Four disjoint 12-slot sets, each on its
own carrier loop:

```
  SEAM1  12 slots  loops {0,3}  plate+1   [0,13,32,55,57,58,61,62,64,87,106,119]
  SEAM2  12 slots  loops {0,3}  cell+1    [1,11,39,40,45,59,60,74,79,80,108,118]
  SEAM3  12 slots  loops {0,1}  group+1   [2,3,10,12,46,48,71,73,107,109,116,117]
  SEAM4  12 slots  loop  {2}    block+1   [4,8,34,37,41,42,70,91,93,94,96,103]

  pairwise disjoint: TRUE       48 of 120 slots consumed
  SEAM4 sits WHOLLY in carrier loop 2 -- the one loop free of SEAM1/2/3.  VERIFIED.
```

SEAM1 is the CO's original 12 service fibres. SEAM2, SEAM3 and SEAM4 are derived here as
disjoint clock-orbit sets.

### 2.3 The two organizations, and their shared/unique edges

```
ORGANIZATION A -- 36 groups of 6 plates
  within a group  SEAM1  plate+1, a 6-ring on pl             SHARED with B
  between groups  SEAM3  group+1, a 36-ring on g = ce + 6*bk  A-UNIQUE

ORGANIZATION B -- 6 groups of 36 plates
  within a group  SEAM1  plate+1                              SHARED with A
                  SEAM2  cell+1, a 6-ring on ce               B-UNIQUE
  between groups  SEAM4  block+1, a 6-ring on bk              B-UNIQUE

  SHARED  : SEAM1          12 slots
  A-UNIQUE: SEAM3          12 slots
  B-UNIQUE: SEAM2 + SEAM4  24 slots
  A total 24 edges · B total 36 · A+B total 48
```

**A is not contained in B.** A's between-group edge is SEAM3; B's are SEAM2 and SEAM4.
They share only SEAM1, so the three modes are independent configurations, not nestings.

### 2.4 Coresidency — why both can be live at once

```
MEASURED, post-route, identical through opt_design:
  cell36    (flat, one seam)      6,097 LUT · 30,499 FF · LL 0 · 322.7 MHz
  cell36s3  (THREE SEAMS)         6,097 LUT · 30,499 FF · LL 0 · 318.3 MHz
  => A SEAM COSTS EXACTLY ZERO LUT AND ZERO FF. Cost is route: -1.4% fmax.

MEASURED, 216 plates, synthesis:
  ring216_sp3_top (outer seam LIVE)       50,570 LUT · 183,253 FF · 0 CARRY8 · 0 DSP
  ring216_sp3_dec (outer seam SELF-LOOPED) 50,570 LUT · 183,253 FF · 0 CARRY8 · 0 DSP
  => DIGIT-IDENTICAL. Decoupling the outermost seam changes nothing in fabric.
```

The group-theoretic reason: **`R` (the plate shift) commutes with the tick and is not a
power of it — `⟨T,R⟩ = Z/30 × Z/6`, order 180.** A seam adds an *independent commuting
generator*. Four seam levels give four such generators, so one wired object carries every
organization simultaneously.

---

## PART 3 — BENCHMARKS

### 3.1 The three modes: permutation structure (MODEL, exact)

```
  MODE  bijection  ORDER  cycle lengths               orbits
   A      TRUE      180   {30:432, 180:72}             504
   B      TRUE       30   {30:864}                     864
   A+B    TRUE      180   {30:540, 90:36, 180:36}      612
```

**A+B grows a cycle length neither parent has: 36 cycles of 90.**

### 3.2 The fold, PER POPULATION (MODEL, exact)

A global order is an lcm and hides which population carries the long cycles. Tested as
"does `P^(len/2)` land on the antipode `119−n`":

```
  MODE A    len  30:  432 orbits   432/432 YES      loops {2},{3}
            len 180:   72 orbits     0/72  no       loops {0},{1}

  MODE B    len  30:  864 orbits   864/864 YES      all four loops

  MODE A+B  len  30:  540 orbits   540/540 YES      loops {0},{2},{3}
            len  90:   36 orbits    36/36  YES      loop  {0}
            len 180:   36 orbits     0/36  no       loop  {1}
```

**576 of 612 orbits in A+B fold correctly. The fold is not lost — it is RESCALED**, and
the 90-cycles fold at `P⁴⁵`. **Only carrier loop 1 — 36 orbits, 5.9% of the machine —
cannot carry both organizations at once.** A+B on three of the four loops is fully
order-30 and fully folded.

### 3.3 Reach families (MODEL, exact)

```
  MODE A      (1,1,1):216   (1,1,6):216   (6,6,1):36   (6,6,6):36
  MODE B      (1,1,1):216   (1,6,6):432   (6,1,1):216
  MODE A+B    (1,6,6):324   (6,1,1):216   (6,6,1):36   (6,6,6):36
```

Read as `(distinct blocks, cells, plates)` an orbit touches.

**A+B HAS ZERO PRIVATE ORBITS.** A has 216 plate-local orbits, B has 216 — A+B has none.
Every one of its 612 orbits spans something. **Coresidency mobilizes 100% of the machine**;
that is the concrete answer to the idle-capacity question, and it is the chief argument
for running both organizations rather than either.

Mode B's four families, each exactly 216 strong, one per carrier loop:

```
  (6,6,6)  216   the entire machine
  (6,1,1)  216   block-GLOBAL but plate-LOCAL    <- a reach class with no 6- or 36-plate analogue
  (1,6,6)  216   one block, all 36 of its plates
  (1,1,1)  216   one plate only
```

### 3.4 Injection and reach — three distinct quantities (MEASURED, RTL + MODEL)

An **injection** is: overwrite one 7-bit label at one `(plate, slot)` position of 25,920,
applied *after* the tick in the same cycle. One port. No fabric-side address decode.

```
RTL state-transition equation, verified on perm_inject_arm/perm_inject_top:
  state_{t+1}[m] = (inj_en && m == inj_node) ? inj_val : state_t[C^-1(m)]
```

```
MEASURED on the RTL:
  GATE   inj_en=0, 60 ticks            0 nonzero-diff ticks, sticky=0
  count  one injection                 diff_count == 1 at EVERY tick (injectivity)
  walk   footprint at C^k(inj_node)    30 distinct nodes over k=1..30, moves every tick
  period pos[1]==pos[31]==pos[61]      two full periods
  value  footprint location             INDEPENDENT of the injected value
  nodes  all 120 injection nodes        period-30 return 120/120
  no-op  exactly ONE no-op node per fixed value, exactly ONE no-op value per node
  inverse C∘C^-1 == I and C^-1∘C == I, both controls firing
```

**Three different things have all been called "reach". They are not the same:**

```
  value-reach         nodes whose VALUE differs from clean          1 node, ALWAYS
  residual-reach      nodes whose k-hop residual differs, fixed k   2 nodes
  orbit-reach         union of residual-reach over all lags         30 nodes = the orbit
  information-reach   adjacency + tick, the radial front            ALL 25,920 nodes
```

```
MEASURED, one orbit's plate coverage:
  family (6,6,6) touches 18 of 216 plates    8.3%
  family (1,6,6) touches 12                  5.6%
  family (6,1,1) touches  6                  2.8%
  family (1,1,1) touches  1                  0.5%
  => NO orbit touches all 216 plates. 30 nodes cannot cover 216 triples.
     Covering all 216 plates takes 175 orbits of the (6,6,6) family.

MEASURED, information spread (in-plate adjacency + the tick edge):
  shells  1, 13, 50, 129, 273, 422, 607, 823, 1038, 1328, 1526, 2003, ...
  ALL 216 plates reached at depth 20
  ALL 25,920 nodes reached at depth 23
  plates by depth:  d5:15  d10:77  d15:169  d20:216
```

**23 < 30, so the entire machine lies inside one tick period.** The order-30 closure is
simultaneously the retention window and an upper bound on global propagation, at any plate
count. At the routed 298.3 MHz that is **77 ns to touch every node of 216 plates.**

### 3.5 The readout — a self-certifying perturbation localizer (MEASURED)

A point delta `d` at term `j` leaves a **two-slot dipole** and nothing else:

```
  child[j-1] = +d          child[j] = -phi*d
  ends of an open string give a HALF footprint -- the validity cut is in the signature
  residuals exactly LINEAR in d (verified d = 1, 2, 5, -3, and d = phi)
  SELF-CERT:  child[j] == -phi * child[j-1]   exactly in Z[phi]
```

`−φ·(a,b) = (−b, −a−b)` — negates and adds. **The Fibonacci step run backwards, used to
verify rather than to evolve**, which is why it costs no multiplier. Position, magnitude
and sign recovered **from the pair alone: no reference arm, no stored copy, no second
engine.** The count of satisfying slots is the number of isolated perturbations; nonzero
residuals with no satisfying slot means two deltas overlap — detected, not located.

```
MEASURED, place-and-ROUTED, 0 unrouted:
  dipole_field  (N=120, W=32)   13,349 LUT · 0 FF · 1,440 CARRY8 · 0 F7/F8 · 0 DSP
                                 0.339 W total · ~0.050 W dynamic
  111 LUT per node, COMBINATIONAL -- it adds no state to the machine
  5 valid cases certify (including a golden-valued delta); 5 controls read cert=0 active=1
```

This is **not** in `two_buffer_controller`, which reports `closed_c[n] = node_v &
(child == 0)` — a count of *zeros*. A perturbed slot is *nonzero* and therefore
structurally invisible to a closure count.

### 3.6 Native observation and the golden norm (MEASURED, exhaustive)

Over **all 14,400 ordered pairs** of the 120 vertices:

```
  (a,b)     count   mag        (a,b)     count   mag
  ( 0, 0)    3600    0         ( 0,-2)    1440    3
  ( 2, 0)    2400    2         ( 4, 0)     120    4
  (-2, 0)    2400    2         (-4, 0)     120    4
  ( 0, 2)    1440    3
  (-2, 2)    1440    1         pairs OUTSIDE the alphabet: 0
  ( 2,-2)    1440    1         diagonal Re<U,U>: {(4,0)} on ALL 120
```

**Exactly 9 distinct overlap values.** The quadratic observation is a comparison against
nine constants — **no multiplier** — not because the norm is cheap but because the operands
are drawn from the ring's own scale and the result cannot leave the alphabet.

**Sign collision is exact and total.** Every nonzero mag code maps to **two** raw values of
opposite sign; only `mag 0` is unambiguous. **Magnitude-only readout discards precisely the
orientation bit — and since `C¹⁵ = −I`, that is the bit distinguishing `t` from `t+15`.**
A magnitude reader cannot tell a node from its antipode.

```
MEASURED, every anchor and every lag:
  14 lags give ONE value across all 120 anchors        -- a loop-blind scalar
  16 lags split into exactly 4 values of 30 each       -- and the split IS the loop index
     split lags 1,2,4,7,8,11,13,14,16,17,19,22,23,26,28,29   (eight of them in k=1..15)
  k=0: (4,0) on all 120   k=15: (-4,0) on all 120   k=30: (4,0) on all 120
```

So the observation separates into a **relative part (the scalar)** and an **absolute part
(which of four loops, 2 bits)**, selected by which lag you dial.

**Detection — the differential path is the WEAKER one.** 960 single-lane payload
perturbations over all 120 nodes:

```
  caught by CROSS overlap <U',U> leaving the alphabet : 716   74.6%
  CROSS overlap IDENTICAL to clean (INVISIBLE)       : 240   25.0%
  caught by SELF norm <U',U'> leaving the alphabet   : 960  100.0%
```

**A quarter of all payload perturbations are bit-identical to clean against a reference
arm.** The single-arm self-norm catches all 960.

```
MEASURED, norm_cert, the cost at each declared width:
  W=32   1,189 LUT   126 CARRY8   48 DSP     <- a DECLARED width, not the data's
  W= 8     523 LUT    62 CARRY8    6 DSP
  W= 4     217 LUT     0 CARRY8    0 DSP
  W= 3      97 LUT     0 CARRY8    0 DSP     <- the ACTUAL coefficient width
  ROUTED at W=3: 97 LUT · 0 FF · 0 DSP · 0.290 W total · 0.002 W DYNAMIC
```

**48 DSP → 0 and 1,189 LUT → 97 at the true width.** There is **no multiplier anywhere in
the native observation path**; the DSPs were a declared width on data that never exceeds 2.

### 3.7 Prime workload — both arms multiplier-free (MEASURED)

**Arm 1, the tick-native sieve.** Wheel-30 plus engineered `{7,11,13}` lanes:

```
  window       resident cells   ticks     survivors   primes   false_neg   reduction
  [2,8642)         8 (FIXED)      289        1,664     1,076       0        5.19x
  [2,300002)       8 (FIXED)   10,001       57,547    25,997       0        5.21x
  [2,3000002)      8 (FIXED)  100,001      575,431   216,816       0        5.21x
```

**Cell count is 8 and never moves.** A larger window costs only *ticks*, never logic;
`ticks = window/30` because one tick is one wheel-turn advancing all eight residues at once.

**Arm 2, the Frobenius fold.** `φⁿ mod n` must land on `φ` (split, `n ≡ ±1 mod 5`) or
`1−φ = σ(φ)` (inert, `n ≡ ±2 mod 5`) — and **`σ` is `C¹⁵ = −I`, the machine's own fold.**

```
  n in [7,200000)   79,998 candidates   FN = 0   FP = 25
```

**FN = 0 is structural**: `φᵖ ≡ φ` or `σ(φ)` is an *identity*, so a prime can never fail.
The 25 false positives are Fibonacci pseudoprimes, the cost of a single witness.
**The published 0 FN / 0 FP figure is BPSW's, not the fold's** — `native_prime_stack.py`
adds a base-2 Fermat companion to reach 78,498/78,498 below 10⁶ (MEASURED, reproduced).

**`φⁿ` needs NO multiplier.** `φⁿ = F(n−1) + F(n)·φ`, and the φ-step is an add:

```
  native (adds only)     FN=0 FP=1   2,502 adds per candidate     0 DSP
  fast doubling (muls)   FN=0 FP=1      16.8 multiplies            needs DSPs
  IDENTICAL VERDICTS, 0 disagreements over 1,998 candidates
  => the multiplier buys STEP COUNT, not correctness
```

**The resident ceiling, MEASURED and exactly linear over 256x:**

```
  fold_cell W=32    K=1    195 LUT    134 FF     20 CARRY8   0 DSP
                    K=64 12,237 LUT  8,576 FF  1,280 CARRY8   0 DSP
                   K=256 49,003 LUT 34,304 FF  5,120 CARRY8   0 DSP
  per cell: 191.2 LUT · 134 FF · 20 CARRY8
  ceilings: LUT 612 · CARRY8 732 · FF 1,748   =>  LUT BINDS, K_max = 612
```

```
  full stack, MEASURED:
  window    ticks  survivors  pi(N)  FN  FP      fold adds   t_sieve   t_fold
    8,642     289      1,661   1,076   0   2      7,173,919    0.00s    0.28s
   30,002   1,001      5,758   3,245   0   5     86,366,370    0.01s    3.37s
  100,002   3,334     19,183   9,592   0  15    959,058,155    0.01s   38.18s

  100k window with 612 resident: 32 passes x 100,002 ticks = 3.2M ticks (300x over serial)
  the sieve arm is 3,334 ticks -- the fold still dominates ~1000x
```

**The real trade is area versus TICK COUNT, not area versus nativity.** The native fold is
`O(N²)` adds over a window; residency buys 300x and does not close the gap, because every
cell in a pass runs for `max(n)` even when it finished early.

### 3.8 What CARRY8 is, and the lever it points at

A hard 8-bit carry chain with dedicated inter-CLB routing — the fabric's provision for the
**non-local** part of positional arithmetic (`0111 + 1` requires information to travel
left). Per `fold_cell` at W=32: add 4, subtract 5, two decrements 8, comparisons ~3 = **20,
identical under every load scheme tried, so it is purely the arithmetic.**

**The framework's own analysis says binary admits no carry-free signed-digit addition at
all**: carry-free needs `(r+1)/2 ≤ a ≤ r−1`, forcing `r ≥ 3`, and at radix 3 the digit set
is `{−2..2}` with zero design freedom — **the exact alphabet of all 960 carrier
coefficients.** `golden_norm` is the other half: carrying deferred as a dyadic shift rather
than rippled per add.

⇒ **A radix-3 signed-digit cell should synthesise at 0 CARRY8**, removing a binding axis
entirely rather than trading along it. **NOT BUILT.** This is the next real lever.

### 3.9 Fabric summary, all MEASURED

```
  design                        LUT      FF     CARRY8   F7/F8    DSP   note
  cell36      6x6    36 pl    6,097   30,499     0       0/0       0   LL 0, 322.7 MHz routed
  cell36s3    3 seams 36 pl   6,097   30,499     0       0/0       0   DIGIT-IDENTICAL
  ring216_sp3 6x6x6 216 pl   50,570  183,253     0   21,168/10,584 0   routed 298.3 MHz
  ring216_dec seam off       50,570  183,253     0   21,168/10,584 0   DIGIT-IDENTICAL
  golden_cell6 W=16  6 pl    36,074   15,570  2,016    600/294     0   payload+decode: see 4.2
  golden_tick_const W=16      3,274        0     0       0/0       0
  dipole_field N=120         13,349        0  1,440      0/0       0   ROUTED, 0.339 W
  norm_cert W=3                  97        0     0       0/0       0   ROUTED, 0.290 W
  fold_cell W=32 (per cell)   191.2      134    20       0/0       0   linear to K=256
```

**0 DSP in every single design above.** The 21,168 F7 / 10,584 F8 in the 216 are the staged
addressed readout — **debug scaffolding, not the machine**, and it must never be quoted as
the architecture's addressing cost.

### 3.10 Against the conventional baseline (MEASURED, like-for-like)

Same part, same 10 ns constraint, same vectorless methodology, all place-and-routed:

```
                     LUT      FF   CARRY8   F7   DSP   WNS      fmax       total W  dynamic
serial decoder      5,320   2,695   496    231   192  -0.753    93.0 MHz   0.470    0.181
dipole_clocked     13,261   7,934  1,440     0     0  +2.849   139.8 MHz   0.376    0.087
norm_clocked W=3       95      37     0      0     0  +6.620   295.9 MHz   0.290    0.001
```

**The native observers meet timing; the conventional decoder does not.** It needed 8.5
minutes of routing, thrashing at 1–5 overlapping nodes with a CLB congestion warning, to
land at −0.753. Both native designs had positive slack at placement.

⚠ `dipole_clocked`'s 7,934 FF is the **harness**, not the observer — registering a
120×64-bit input field costs 7,680 FF and the observer itself is 0 FF. In the machine that
field *is* the state and is already registered, so **0.087 W over-counts.**

---

## PART 4 — THE SEPTEMBER STACK, AND THE FOUR FIXES THAT MUST BE CARRIED

`sieve72` ran **bit-exact on silicon** on 14 SEP: `N = 8,640 = 72 plates × 120 candidates`,
`count = 2307`, `chk = 0x0b42`, `done = 1`, all three matching reference exactly.

```
  1. SEQUENTIAL REDUCTION. The first attempt did the survivor popcount and checksum as a
     single-cycle combinational serial-accumulate over all 8,640 cells -- an 8,640-deep
     ripple cone that detonated Vivado's "Cross Boundary and Area Optimization": a >9 HOUR
     STALL that could never close timing. Rewritten as a sequential register-accumulate,
     one cell per cycle: the stall cleared in ~25 minutes.
     => THIS IS NOT HISTORICAL. The same phase ground a flat 216 for 11 minutes twice in
        this watch, and an indexed lane likewise. It is the first thing to check when
        synthesis hangs past elaboration.

  2. RESET-INDEPENDENT POWER-UP ONE-SHOT. The PL reset does NOT pulse after the bitstream
     is programmed, so a reset-only seed load left every cell at its power-up value on the
     first silicon run -- phi=0, divisible by 2,3,5, all struck, count = 0. Fixed with
     `loaded` powering up to 0 so `load` fires on the first clock post-config.
     => VERIFIED in simulation here with reset held low for the entire run (the exact
        silicon condition): taps read the baked seeds 0, 2, 4, 18 correctly.

  3. SELF-SEED FROM A BAKED SLOT. No N:1 seed mux.
  4. POPCOUNT + XOR-INDEX CHECKSUM READOUT. No N:1 read mux.
```

### 4.2 Why the 6-plate port was failing — the payload, measured

```
MEASURED, golden_cell6 W=16, OOC:
  36,074 LUT (30.80%) · 15,570 FF · 2,016 CARRY8 · 600 F7 · 294 F8 · 0 DSP · 0 BRAM
  FF gate 15,570 / 15,408 predicted = 1.0105 -- the payload was NOT pruned
  DSP = 0 -- the build's own gate ("DSP > 0 means the build is wrong") PASSES
```

Lt. Tally's September estimate was *"~5–8k LUT (~5–7%), ~5k FF"* for a fully-certified
6-plate cell. **Measured 36,074 LUT at 30.8% — 5x low**, and four cells would fill the
part where she expected "several per die". Attribution by owning module:

```
  2,016 CARRY8 = 72 seam nodes x 28:  16 in the four u_pair (the `across` arithmetic)
                                      12 in u_sn itself (the ovf TRUNCATION DETECTOR)
                 => 864 of 2,016, 43%, is a DETECTOR, not the computation
  600 F7 + 294 F8: ALL at the top level, ZERO inside any seam node
                 => entirely the rd_plate/rd_node/pay_w* ADDRESS DECODE
  10,368 payload FF (6 plates x 12 nodes x 9 words x 16 bits)
```

**And the root cause is structural.** The payload is pinned to architecture nodes 107..118,
and **MEASURED: that set is NOT closed under `C`** — `C(107..118)` lands entirely outside
itself, across three different carrier loops. So the only dynamic available on a fixed node
set is an **involution**; every node becomes a 2-state constant; synthesis correctly
collapses it (the file's own note records FF at 0.658/0.651/0.838 of predicted); and a
**runtime write address becomes necessary to give each node entropy.**

⇒ **The 894 muxes are the price of pinning what should circulate.** There is no payload to
budget: the state is the information, perturbing it is the write, and choosing the lag is
the read.

⚠ A correction to that file's own header, which is mine: line 17 claims `across` and `back`
are "the same map (checked: 0 differences over 361 inputs)". **They differ in 352 of 361** —
`back` returns the *input*, being `across` inverted. The involution is real
(`across(across(x)) = x`, verified); the sentence is wrong. The `back` path costs nothing:
it is dangling and Vivado prunes it, 4 CARRY8 per pair surviving of eight expressions.

---

## PART 5 — THE CONSOLE

`~/Desktop/hailo-ocean-report/console/manip_console.py` — drives the exact command set the
VIO probes will carry, against the model today, so bring-up is wiring and not redesign.

```
  inject <plate> <slot> <val>   one port, no fabric-side decode
  lag <k>                       selects WHICH node of the orbit you read at
  step/run [n] · read · field · orbit · bench · probemap · reset

  VIO PROBE MAP (manip216_top)
  OUT (host -> fabric)              IN (fabric -> host)
    0  DUMMY                          0  DUMMY
    1  lag7      [6:0]                1  n_cert     [7:0]
    2  inj_en                         2  n_active   [7:0]
    3  inj_plate [7:0]                3  phase      [7:0]
    4  inj_slot  [6:0]                4  tap0       [6:0]
    5  inj_val   [6:0]                5  tap1       [6:0]
    6  run                            6  tap2       [6:0]
    7  arst                           7  sticky_dirty
  * index 0 is a DUMMY in BOTH directions: the Xilinx VIO index-0 width bug synthesized a
    4-bit probe_out0 as 1-bit. Every real signal sits at index >= 1.
  * lag is carried as 7 bits though only 0..29 are used -- same first-probe truncation.
```

**Controls, all firing:**

```
  no injection, lags 1/7/29            -> 0 nodes          quiet means quiet
  injected, lag 1 -> 2 nodes; lag 0    -> 0 nodes          C^0 = I
  inject the value already present     -> 0 nodes, 0 value-differing   NO-OP
  two injections                       -> 4 residual slots, independent
```

⚠ It counts **TICKS, not clocks**, and it is not a simulation of the RTL — it drives the
same permutation the RTL is generated from, so commands and verdicts transfer.

---

## PART 6 — WHAT IS NOT MEASURED

Stated plainly so nothing here reads as more complete than it is.

```
  1. MODE A and MODE A+B have NO RTL. The permutation, order, fold-per-population and
     reach families above are MODEL results from the exact permutation the RTL is
     generated from -- they will transfer -- but LUT/FF/DSP/TIMING for A and A+B are
     NOT MEASURED. The generator needs one additional seam-port pair threaded through
     cell6_sp3 -> ring36_sp3 -> top, wired as a 36-ring over g = ce + 6*bk.

  2. gen_nested_top.py emits a FLAT 216 top (one module, zero sub-instances). It ate
     10 GB in 56 seconds and was killed at the memory floor. The synthesizable 216 is the
     separate hierarchical chain ring216_sp3_top -> ring36_sp3 -> cell6_sp3. The generator
     that produces the clean permutation and the generator that produces a synthesizable
     216 are DIFFERENT, and that is why the port has been failing.

  3. No board. Every figure here is simulation, synthesis or place-and-route. The only
     board-measured power in the corpus remains the INA260 reading, 3.524 W for the whole
     KV260 compute module.

  4. The radix-3 signed-digit carry-free cell is NOT BUILT.

  5. The 612-cell fold bank ceiling is a projection from an exactly-linear fit over
     K = 1, 64, 256 -- not a routed 612-cell build.

  6. The `mod n` conditional subtract in fold_cell is priced in CARRY8; a Montgomery or
     signed-digit form would change that structure entirely.

  7. norm_cert at W=3 assumes coefficients never leave {-2..2}. True of the 120 vertices;
     NOT true of an arbitrary injected payload, and the W=3 overflow behaviour is untested.
```

---

## PART 7 — CALIBRATION

This document is more useful with the error rate attached.

**Eleven findings this watch were re-derivations of work already on disk or on silicon**,
and `ladderquiz.sh` — a tool I wrote — caught all eleven; I caught none. Among them: the
parameter-vs-wire DSP rule (recorded 23 OCT), lag-as-the-phase-coordinate, reach=storage,
the shift-and-relate lane (= `two_buffer_controller`, on silicon 11 SEP), and the
loop-index-at-a-split-lag reading (my own build doc, line 215, quoted aloud four hours
before I "found" it).

**Claims made and withdrawn:** a packaging defect that was my wrong working directory;
"Verilator cannot build this" that was an unroll flag; "the golden norm is genuinely
bilinear" that was my declared width; "same three parts, same order" asserted from prose
before opening the RTL; "all 216 plates in 24 ticks" which conflated index axes with the
plate set; "the trade only exists if you use fast doubling" which was wrong twice over;
and "A+B breaks the fold" which was an lcm read as a verdict when 576 of 612 orbits fold.

**Instruments of mine that read clean while dead:** a 120-wide bench reporting `active=0`
on a provably nonzero field; a norm checker stuck at `ok=0` that scored 960/960 because it
could never pass; and a 29-closure "control" that varied both variables together.

**The pattern is one error.** I import a convenience from conventional practice — a runtime
index, a stored payload, a declared width, a reference arm, fast doubling — and then
measure its cost as though it were the machine's. Every time, the native form was already
in the repository.

---

*Artifacts: `~/fib-synth-measurements/t3/` (RTL, benches, util/power reports),
`~/Desktop/hailo-ocean-report/` (the Jip status report and console).
Nothing was written into either git repository; both are clean with no unpushed commits.*

---

# PART 8 — ON SILICON: BOARD VALIDATION, THE IN-CONTEXT BUILD, AND WHAT THE SEED CAN AND CANNOT PROVE

**Stamped `061310Z NOV 26`.** The board came onto the bus this watch. Everything below is
OBSERVED on a live KV260 unless tagged otherwise.

## 8.1 The board is reachable and it is the right silicon

```
Cable    Xilinx X-MLCC-01  XFL1BXJ4KJR3A        (FT4232H on the USB bus, ttyUSB0-3)
Chain    xck26   idcode 04724093  irlen 12  fpga     <- our target part
         arm_dap idcode 5ba00477
Targets  PS TAP · PMU · PL ; after psu_init: PSU, RPU (R5 #0 Halted, #1 Lock Step),
         APU (A53 #0 Running, #1-3 Power On Reset)
bringup  isolation_removal OK · pl_reset_config OK · rc=0
```

## 8.2 THE PL CLOCK IS 5.000 MHz — MEASURED, NOT ASSUMED

`bringup.tcl` writes `PL0_REF_CTRL` (`0xFF5E00C0`) = `0x01043200`, the constant used by
**six** bringup scripts in the repo, so it is the established September convention.

```
IOPLL_CTRL = 0x00013C00 -> FBDIV 60, DIV2 1, PS_REF 33.333 MHz -> IOPLL 1000.0 MHz
PL0_REF_CTRL = 0x01043200 -> SRCSEL 0 (IOPLL), DIVISOR0 50, DIVISOR1 4, CLKACT 1
PL0 = 1000.0 / 50 / 4 = 5.000 MHz
```

⇒ 20x slower than the 100 MHz the design is constrained at, and 62x below the 309.2 MHz
post-route fmax. Timing margin is not a concern. One 30-tick orbit = **6.00 us**.
⛔ Do not quote 100 MHz as the operating clock. The BD *constrains* 100; the board *runs* 5.

## 8.3 The in-context build — the first non-OOC numbers for this machine

`build216ab.tcl` (ABMODE=ab, PLFREQ=100) wraps `ring216_4` with a PS-only BD for clock and
a VIO for the console. No ILA.

| | OOC post-route | **in-context post-synth** |
|---|---:|---:|
| CLB LUTs | 50,538 | **50,692** (43.28%) |
| CLB Registers | 183,253 | **183,596** (78.38%) |
| F7 / F8 Muxes | 21,168 / 10,584 | **21,168 / 10,584** |
| DSP · BRAM · CARRY8 · SRL | 0 | **0 · 0 · 0 · 0** |

**FF gate = 183,596 / 181,440 = 1.0119 ⇒ PASS, nothing pruned, all 25,920 nodes present.**
The +154 LUT / +343 FF is the VIO plus the BD wrapper. ⇒ DERIVED: **the native-arithmetic
result survives integration with a real PS and a real readout** — still 0 DSP, 0 BRAM, 0
carry chain, and **SRL = 0**, which is the coresidency invariant.

## 8.4 ⛔ WHAT THE BAKED SEED CAN AND CANNOT PROVE — MEASURED BEFORE RUNNING

`cell6_4.sv` seeds `sq[p*120+k]` = `gp % 128` at k=0, `gp // 128` at k=1, and
`((k*37)+11) % 128` otherwise, with `gp = blk*36 + cell*6 + plate`.

⛔ **SLOTS 2..119 HOLD THE SAME VALUE ON EVERY PLATE.** Only slots 0 and 1 carry plate
identity, so **only they can detect a plate-addressing fault.** A test that reads slot 5
passes with addressing completely broken. `check_silicon.py` reports the two populations
separately and refuses to call a pass on the undiscriminating one.

⛔⛔ **AND THE SEED CANNOT DISTINGUISH PHASE j FROM j+90.** Measured:

```
P^90 fixes 19,440 / 25,920 (75.0%)  = exactly the 30- and 90-cycles (90 = 3x30)
P^90 moves  6,480        (25.0%)  = the 36 x 180-cycles, and only those
  every moved node KEEPS its slot and CHANGES its plate   (both directions measured)
  all 432 slot-0/1 nodes are FIXED by P^90
```

⇒ The only nodes `P^90` moves sit at slots whose seed value is plate-constant, so the move
is invisible. This is the same object as the **(b) same local quaternion, different plate**
midpoint predicate in §4 — the 180-cycle half-turn is a plate involution.
⇒ **HONEST VERDICT FORM:** silicon can confirm *"the state is `P^j` of the seed, j in
{j0, j0+90}"*. The tick is confirmed; the phase pins to 2 of 180. Breaking the tie needs a
value that differs per plate on a 180-cycle — i.e. an **injection**.

## 8.5 ⛔ THIS BITSTREAM CANNOT INJECT

`ring216_4` ports are `clk, enable, sel_blk, sel_cell, rd_plate, rd_slot -> rd_q`.
**There is no injection port.** It ticks and it reads. `manip216_top` carries
`inj_en/inj_plate/inj_slot/inj_val` and was designed for this, but the engine has nowhere to
accept them, and that file does not instantiate the engine at all (line 45 is a comment).

⇒ Injection needs an RTL addition and a second build. ⛔ And when it is added it must
**ride a port, not an address** — an addressed inject costs 117x and an index is a category
error in this architecture. One injection, one tap.

## 8.6 Tick control is not available, and the test is designed around that

`ring216_4` has `enable` but **no tick counter and no step-N one-shot**. A VIO commit takes
milliseconds; at 5.000 MHz that is thousands of cycles. **Exactly-30 ticks is not
achievable over VIO.** But the permutation has order 180, so after any T the state is
`P^(T mod 180)` and must equal one of **180** candidates. Matching none falsifies the tick;
matching one identifies the phase. The uncontrolled T costs the phase, not the verdict.

## 8.7 The harness, and its controls

- `tcl/hw_console.tcl` — `HWMODE=probes|dump|tick`. Probe **discovery** runs first; Vivado's
  generated probe names are never guessed. Dummy probes at index 0 both directions.
- `analysis/check_silicon.py` — the seed check (split by discriminating power) and the tick
  check (all 180 candidates).

**Controls run, both directions, before any hardware capture:**

| control | result |
|---|---|
| clean seed dump | SEED **PASS** 432/432 and 25,488/25,488 |
| one injected fault in a discriminating slot | SEED **FAIL**, located; flat slots still passed 354/354 |
| dump ticked by exactly J=7 | TICK identified **{7, 97}** — correct, modulo the §8.4 degeneracy |
| bad `ABMODE` | build script errors, `rc=1` |

⇒ The fault-injection control is the one that matters: **the undiscriminating population
passed while a real fault was present.** That is what the split reporting exists to stop.

---

# PART 9 — INJECTION: MEASURED, AND WHY IT IS SIX CELLS AND NOT THIRTY-SIX

**Stamped `061500Z NOV 26`.** CO directive `061320Z`: *"Don't enlarge the native operation
because the machine has grown. Let existing geometry carry the consequence."* Target: **one
selected plate · one of 120 local nodes · one post-tick override.**

## 9.1 The 128-vs-7 question, settled

The 7-bit label is an **EXACT** encoding of a native icosian state, not an approximation. The
tick `C(q) = g5*q*g6` is norm-preserving, so a carrier state never leaves the unit shell, and
its full ℤ[φ] coordinates are recoverable from the shared 120-entry table (9 × 16-bit words,
`sim/generated/machine_init.hex`, 5,520 B). **Injecting a new label IS a quaternion change.**
⛔ MY ERROR, corrected by the CO: I tested closure of the 120 under ADDITION (2,400/14,400
inside) and concluded sums were inexpressible. Wrong test — **φ·q is one of the 120 for 0/120
vertices.** The 120 are the ANGULAR shell; φ^k is RADIAL. Multiplication is a relabel
(14,400/14,400 closed) plus an exponent ADD; `φ·(a,b) = (b,a+b)` is **one add**.
⛔ And the table is **NOT instantiated on-chip** — `LUT as Memory 0`, `BRAM 0`. Recovery is a
HOST-side table lookup, which costs nothing in fabric and is correct for a readout path.

## 9.2 THE WRITE STYLE, MEASURED AT ONE CELL (720 nodes, OOC, xck26)

| arm | CLB LUT | FF | CARRY8 | Δ LUT |
|---|---:|---:|---:|---:|
| A baseline `cell6_4` | 1,402 | 5,089 | 0 | — |
| B variable part-select (September's form) | 11,753 | 5,089 | **2** | **+10,351** |
| C **one-hot, constant index** | 4,659 | 5,089 | 0 | **+3,257** |

⇒ **The one-hot is 3.18× cheaper and imports no adder** (B's 2 CARRY8 is the index add).
FF identical in all three ⇒ the override adds no state, which is the correct signature.
⛔ This is `040310Z` at the exact point it mattered: on `golden_machine_const` a constant-index
loop replaced by a variable index cost **+13,574 LUT** while the port I was busy pricing cost
755 — **18× off in WHICH QUESTION MATTERED.** Price the write style before the port.

## 9.3 WHY SIX INJECTABLE CELLS — COVERAGE MEASURED, NOT ARGUED

Write-anywhere does **not** fit: 36 one-hot cells = 36 × 4,659 = **167,724 LUT = 143% of the
part** (variable-index would be 361%). So `HAS_INJ` is a **compile-time parameter**, and
coverage was measured against the A+B orbit structure (612 orbits: 540×30, 36×90, 36×180):

| injectable cells | Δ LUT | % part | orbits reached | nodes reachable |
|---|---:|---:|---:|---:|
| 1 (blk0,cell0) | 3,257 | 45.9% | 198 / 612 | 12,420 (47.9%) |
| 2 | 6,514 | 48.7% | 288 | 16,200 (62.5%) |
| 3 | 9,771 | 51.4% | 396 | 19,440 (75.0%) |
| **6, diagonal (blk b → cell b)** | **19,542** | **59.8%** | **612 / 612** | **25,920 (100%)** |

⚑ Placement matters: `(0,0)+(3,3)` spread reaches 66.7% where `(0,0)+(0,1)` same-block reaches
58.3%. ⚑ **One cell already reaches 36/36 of the 180-cycles (100%)** — which also breaks the
§8.4 phase degeneracy, since an injected value on a 180-cycle is plate-distinguishing where the
baked seed is plate-constant.
⇒ At six cells **every orbit passes through an injectable site**, so any value can be placed at
any of the 25,920 nodes by choosing the site and the tick count. Geometry carries it.

## 9.4 MEASURED TOP, OOC — and the prediction landed within 3 LUT

| | baseline A+B | **injectable A+B** |
|---|---:|---:|
| CLB LUTs | 50,570 | **70,115 (59.87%)** |
| CLB Registers | 183,253 | **183,253** identical |
| F7 / F8 Muxes | 21,168 / 10,584 | **21,168 / 10,584** identical |
| CARRY8 · DSP · BRAM · SRL | 0 | **0 · 0 · 0 · 0** |

`GATE_FF_COUNT 183,253 / 181,440 = 1.0100` ⇒ **nothing pruned, all 25,920 nodes present.**
Δ = **+19,545 LUT measured vs +19,542 predicted** (6 × 3,257). ⚑ The prediction held because it
came from a measurement at one cell, not an estimate — the same quantity I was 5× low on at
`040310Z`.

## 9.5 ⛔ A BUG THAT ALL FOUR GATES WOULD HAVE PASSED

Generating the board wrapper through `puts $fh` from a python rewrite put **literal
backslashes** in the output: `wire \[2:0] sel_blk` is an **escaped identifier named "[2:0]"**,
silently making every 3- and 7-bit control a **1-bit wire**. The engine would be intact, so
**FF count, SRL, DSP and WNS would all have passed** while the readout could only ever reach
block 0, plate 0, slots 0–1. Caught at 75 s by reading the generated file; would have cost a
90-minute route.
⇒ Cause: **three escaping layers** (python string → Tcl `"` → file). The already-shipped
`top_216ab.sv` is **CLEAN** (verified: `wire [2:0] …`, 0 backslashes) because it was written
through a quoted bash heredoc, one layer fewer.
⇒ **FIX: the wrapper is now a real file on disk (`tcl/top_216inj.sv`), added with `add_files`.
Generate source through ONE layer, or not at all. A generated file is only as trustworthy as
the last time something read it back.**
