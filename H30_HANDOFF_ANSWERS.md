# ANSWERS TO THE H30 MULTI-SHEET CARRIER HANDOFF

**Answering** `HAILO_H30_Multisheet_Carrier_Technical_Handoff.md`
**Stamped** `061200Z NOV 26` · model `plate1/cell216_model.json` route table + `sim/generated/perm.hex`
**Commit** `icosian-lattice-computer @ 80456ee` · scripts in this repo
**Classification** OBSERVED (a tool produced it) / DERIVED / HYPOTHESIS

---

## 0. The accounting correction is accepted, and it was against me

I reported "576 of 612 orbits fold correctly = 94%". That counted **cycles**. By **node
share** the 180-cycle population is 36 × 180 = **6,480 nodes = 25.0%**, so the
fold-compatible share is **75%, not 94%**. OBSERVED:

```
  len  30   540 cycles   16,200 nodes   62.5%
  len  90    36 cycles    3,240 nodes   12.5%
  len 180    36 cycles    6,480 nodes   25.0%
                          ------
                          25,920
```

---

## 1. H1 — CONFIRMED, exhaustively (OBSERVED)

`project_q(P^t(p,q)) = C^t(q)`, tested as `slot(P(x)) == C(slot(x))` for **every node and
every tick**, not sampled:

```
  MODE A    0 failures / 25,920
  MODE B    0 failures / 25,920
  MODE A+B  0 failures / 25,920
```

**The local quaternion label obeys the native tick everywhere, including at every seam
crossing.** A seam never breaks the tick — it moves only the sheet. Check 4 (searching for
an alternative projection) is therefore **not required**: the strict equality holds.

## 2. Check 5 — `P^30` IS A PURE SHEET MAP (OBSERVED)

Local slot preserved on **100% of every population in every mode** — 64,800 member-checks,
no exceptions:

```
  mode  len   cycles   nodes    share   P^30 slot-preserved   P^30 order   plates visited
  A      30     432   12,960    50.0%   12,960/12,960          1            1
  A     180      72   12,960    50.0%   12,960/12,960          6            6
  B      30     864   25,920   100.0%   25,920/25,920          1            1
  A+B    30     540   16,200    62.5%   16,200/16,200          1            1
  A+B    90      36    3,240    12.5%    3,240/3,240           3            3
  A+B   180      36    6,480    25.0%    6,480/6,480           6            6
```

**`P^30` order on an orbit is exactly `length/30`.** DERIVED: the 90- and 180-cycles are
**3-sheet and 6-sheet coverings of the single 30-clock**, as H1 predicts.

## 3. Check 6 — the three predicates, kept distinct (OBSERVED)

(a) exact same full state · (b) same local `q`, different plate · (c) antipode `q`, any plate

```
  mode  len   midpoint t   (a)      (b)      (c)
  A      30       15         0        0   12,960   ALL antipode
  A     180       90         0   12,960        0   ALL same-q-other-plate
  B      30       15         0        0   25,920   ALL antipode
  A+B    30       15         0        0   16,200   ALL antipode
  A+B    90       45         0        0    3,240   ALL antipode
  A+B   180       90         0    6,480        0   ALL same-q-other-plate
```

**Every prediction in the handoff table is exact.** `45 mod 30 = 15` → antipode;
`90 mod 30 = 0` → same local `q`. DERIVED: **the 180-cycles are not broken.** Their
midpoint is a **plate involution with the quaternion fixed** — predicate (b), a
fixed-point-free action on the cycle that is simply not the original quaternion antipode.
My earlier "the fold fails on loop 1" was predicate (c)'s absence read as no involution.

## 4. Check 7 — the H6 identification (OBSERVED, with the limit stated)

The H6 fiber system constructed from the vertex table, not assumed:

```
  left-mult  by g6  valid permutation, 20 orbits of 6      <- the H6 fiber system
  right-mult by g6  valid permutation, 20 orbits of 6
  left-mult  by g5  valid permutation, 24 orbits of 5
```

**Commutation with the tick `C(q) = g5·q·g6`:**

```
  C o R_g6 == R_g6 o C   TRUE      <- the RIGHT H6 action commutes
  C o L_g5 == L_g5 o C   TRUE
  C o L_g6 == L_g6 o C   FALSE     <- the LEFT one does NOT
```

**Geometry against the four clock loops:**

```
  RIGHT-H6 fibers, clock loops touched:  {1: 20}         every fiber INSIDE one loop
  LEFT-H6 fibers,  clock loops touched:  {1:2, 2:6, 3:12}   transverse
```

DERIVED: the tick-aligned H6 action is the **right-handed** one. This is a chirality result,
not a factor-6 coincidence.

**Are the seams H6 fibers?** A 12-slot seam would be two whole fibers:

```
  SEAM1   two WHOLE right-H6 fibers      YES
  SEAM2   two WHOLE right-H6 fibers      YES
  SEAM3   two WHOLE right-H6 fibers      YES
  SEAM4   cuts 5 fibers, counts [2,2,2,3,3]   NO
```

OBSERVED: **`SEAM1` — the CO's original 12 service fibres — is exactly two whole right-H6
fibers.** Tally's "H6 service fibers" naming is verified against explicit node maps.
`SEAM2` and `SEAM3`, derived here as disjoint clock orbits, also land on whole fibers.
**`SEAM4` was chosen from a free clock orbit — the wrong invariant — and is not aligned.**

**Rebuilt `SEAM4` from two whole right-H6 fibers** (`seams4_h6.json`,
`[4,5,28,31,33,34,85,86,88,91,114,115]`, 14 fibers were free) and re-measured:

```
  mode   clock-orbit SEAM4            whole-H6-fiber SEAM4
  A      180 {30:432,180:72}          180 {30:432,180:72}      IDENTICAL
  B       30 {30:864}                  30 {30:864}             IDENTICAL
  A+B    180 {30:540,90:36,180:36}    180 {30:540,90:36,180:36} IDENTICAL
  H1 failures 0 in every case, both choices
```

OBSERVED: H6 alignment makes no difference to order, cycle census, node share or midpoint
behaviour. I reported that as "changes nothing". **THAT WAS OVER-CLAIMED AND JIP CAUGHT IT:
two permutations can share every cycle statistic and differ in their symmetry
relationships.** See §4b.

## 4b. Check 7, continued — RIGHT-H6 EQUIVARIANCE (OBSERVED). The alignment DOES matter.

Jip's test, distinct from anything above. Extend the right-H6 action to the full machine on
the quaternion slot while leaving the plate untouched:

```
  R~(p,q) = (p, q*g6)          N_fail = #{x : P(R~(x)) != R~(P(x))}
```

Over all 25,920 states, both seam choices, all three modes:

```
  mode  SEAM4                    N_fail   where the failures sit
  A     clock-orbit (original)        0   -   (mode A does not use SEAM4: no exposure)
  A     whole right-H6 fibers         0   -
  B     clock-orbit (original)    2,160   1,080 IN SEAM4 · 1,080 where R6 lands IN SEAM4
  B     whole right-H6 fibers         0   -
  A+B   clock-orbit (original)    2,160   1,080 IN SEAM4 · 1,080 where R6 lands IN SEAM4
  A+B   whole right-H6 fibers         0   -

  CONTROL  L_g6, which does NOT commute with the tick:  N_fail = 25,920 (ALL states)
```

**Right-H6 equivariance is BROKEN on 2,160 states by the clock-orbit seam and PERFECTLY
RESTORED by the fiber-aligned one.** The failures localize exactly where predicted: split
in half across the boundary of the selected slot set, 1,080 inside SEAM4 and 1,080 where
`R_g6` maps into SEAM4 from outside. Mode A reads 0 for both because it does not use SEAM4
— the test reports no exposure rather than a false pass. The left-H6 control fails on every
state, so the instrument can fail.

```
  property                      clock-orbit SEAM4   H6-aligned SEAM4
  H30 projection (H1)           preserved            preserved
  cycle lengths                 identical            identical
  sheet-return orders           identical            identical
  whole right-H6 fibers         NO                   YES
  full right-H6 commutation     BROKEN, 2,160        HOLDS, 0
```

DERIVED, and it is the positive result from the H6 correction: **two architectures with
identical recurrence statistics and different global symmetry.** A seam built from whole
fibers is invariant under right-H6 rotation, so a rotated member stays within the same seam
assignment and the destination rule stays consistent. A seam cutting five fibers sends some
rotated members outside the set, and those receive a different plate offset than their
unrotated partners.

⇒⇒ **THIS RETIRES MY CLAIM THAT "A SEAM IS ONLY A CHOICE OF DESTINATION INDEX".** That
holds for order and cycle structure. It does **not** hold for symmetry: *which slots* carry
a crossing determines whether the carrier's native right-handed H6 action survives at 216
plates. The slot choice was never free; I had not measured the axis on which it mattered.

⚠ The sheet/fiber distinction is unaffected. This tests their **compatibility**, not their
identity. A six-sheet plate orbit is still not a six-element quaternion fiber.

⛔ **NOT SHOWN, and the handoff was right to warn:** no identity between the 6-element
**sheet** set and a 6-element **H6 fiber**. They live on disjoint coordinates — the sheet map
moves the plate and fixes the slot; the H6 action moves the slot and fixes the plate — so
they **commute trivially**, and that commutation is not evidence. **The factor 6 remains a
factor 6.** A 90-cycle's 3-step and a 180-cycle's 6-step sheet return are inter-plate cyclic
actions whose identification with H6 is unproven.

## 5. Check 8 — all three modes diagnosed (OBSERVED)

Done; the tables in §2 and §3 cover A, B and A+B with identical methodology. Two items
worth separating out:

- **Mode A is 50/50 by node share**, not the 432-vs-72 cycle ratio: its 72 long cycles are
  12,960 nodes, half the machine, all 6-sheet.
- **Mode B is pure single-sheet at 100%** — 864 cycles of 30, every midpoint the antipode.

## 6. Interpretive outcome, per the handoff's own menu

**"H1 confirmed: 90/180 are mathematically multi-sheet lifts of H30 under a measurable
projection."** That is the outcome. The projection is `slot(·)`, it is exact with zero
failures over 25,920 nodes in all three modes, and `P^30` realises the sheet action with
order `length/30`.

Whether the sheet permutations match an existing H6 group action **or only a derived
inter-plate cyclic action** is the open question, and the evidence currently available —
a shared factor 6 on disjoint coordinates — cannot distinguish them.

**Not claimed:** independent arithmetic, hardware-free storage, any electromagnetic effect,
or performance gain from the longer loops. None of that is tested here.

## 7. Reproducibility

```
  model inputs   icosian-lattice-computer/plate1/coupled_routes.json   (108 local + 12 cross)
                 icosian-lattice-computer/sim/generated/perm.hex        (the native tick C)
                 icosian-lattice-computer/sim/generated/machine_init.hex (120 x 9 words)
  seam sets      seams4.json  (clock-orbit SEAM4)
                 seams4_h6.json  (whole-H6-fiber SEAM4)
  H6 actions     h6_actions.json  (L_g6, R_g6, L_g5 as explicit 120-permutations)
  generators     g5 = [(0,-1),(-1,0),(1,-1),(0,0)]   g6 = [(1,0),(0,-1),(0,0),(1,-1)]
                 in halved units, from golden_qmul_lc.sv / golden_qmul_rc.sv
```

**Standing constraints honoured:** no RTL was modified, no payload mover introduced, no DSP
arithmetic added, and no alternative nested structure substituted. The 36×6 and 6×36
co-resident organizations are preserved as specified.

---

## 4c. The joint action of S = P^30 and R~ — DIRECT PRODUCT (OBSERVED)

Jip's follow-on: given `S R~ = R~ S`, is the joint orbit structure a direct product, or
does the seam geometry constrain the two coordinates? Computed on the H6-aligned
configuration over all 25,920 states:

```
  mode  P-cycle   S order   joint orbit   max possible   verdict          count
  A       30        1            6             6         DIRECT PRODUCT   2,160
  A      180        6           36            36         DIRECT PRODUCT     360
  B       30        1            6             6         DIRECT PRODUCT   4,320
  A+B     30        1            6             6         DIRECT PRODUCT   2,700
  A+B     90        3           18            18         DIRECT PRODUCT     180
  A+B    180        6           36            36         DIRECT PRODUCT     180
```

**Every joint orbit attains its maximal size `(len/30) x 6`.** Stabilizers are trivial
throughout — no state is identified under any nontrivial `S^i R~^j`. **The 36-position
maximal joint orbit does occur: 180 of them in A+B.**

Node accounting closes exactly, so the decomposition is complete:

```
  A+B   2,700 x 6 = 16,200   ·   180 x 18 = 3,240   ·   180 x 36 = 6,480
        16,200 + 3,240 + 6,480 = 25,920
```

DERIVED: **the A+B state space factors as (sheet) x (H6 fiber) with no residual coupling.**
The six-sheet recurrence is an **independent plate cycle alongside H6**, not a more
constrained geometric organization. `(sheet index, fiber index)` is therefore a genuine
coordinate system on the machine, and because `S` and `R~` commute, either coordinate can
be advanced without disturbing the other.

⚠ Still NOT an identification. The sheet set and the fiber remain different coordinates;
the direct-product result says they are **independent**, which is the opposite of being the
same object.

## 4d. The boundary signature — a reusable diagnostic (OBSERVED)

```
  fibers CUT by the original SEAM4: 5    (intersections [3,2,3,2,2] = 12 slots)
  2160 / 216 = 10 violations per plate
  1080 / 216 =  5 per plate ORIGINATING inside SEAM4
  1080 / 216 =  5 per plate ENTERING under R_g6
  => 5 cut fibers x 2 directions = 10 per plate
```

DERIVED: **`N_fail / (216 x 2)` counts the severed fibers directly.** A seam generator can
report how many right-H6 fibers it cut without enumerating fibers at all — one commutator
sweep gives the number.

## 4e. The design rule, scoped as Jip scoped it

**For this native right-handed carrier: build seams from whole right-H6 fibers.** This is a
**verified requirement for maintaining right-H6 equivariance**, not an unrestricted rule for
every future seam — a transformation that deliberately breaks or exchanges symmetries would
be entitled to cut fibers on purpose. The requirement is: if you want
`P R~ = R~ P` at 216 plates, the crossing slots must be whole fibers of `R_g6`.

Bridge between the two findings, stated as the relation it is:

```
  P R~ = R~ P   =>   P^n R~ = R~ P^n   for every n, INCLUDING n = 30
```

So right-H6 rotation commutes with the sheet-return operation itself. **The right-H6
symmetry and the longer sheet-return cycles are compatible operations in the same machine.
Not identical. Compatible.**

## 4f. THIRD CORRECTION — H6 alignment also redistributes REACH (OBSERVED, `061250Z`)

Found while writing `analysis/verify_216.py`, which runs every check from one script against
either seam set. **H6 alignment changes the reach families, which I never checked when I
claimed "changes nothing":**

```
                 clock-orbit SEAM4                        whole-H6 SEAM4
  MODE A    (1,1,1):216 (1,1,6):216 (6,6,1):36 (6,6,6):36   IDENTICAL
  MODE B    (1,1,1):216 (1,6,6):432 (6,1,1):216          -> (1,1,1):216 (1,6,6):216
                                                             (6,1,1):216 (6,6,6):216
  MODE A+B  (1,6,6):324 (6,1,1):216 (6,6,1):36 (6,6,6):36 -> (1,6,6):216 (6,1,1):216
                                                             (6,6,1):36  (6,6,6):144
```

**Mode B goes from three reach classes to four, each exactly 216, gaining a `(6,6,6)`
machine-spanning family the clock-orbit version does not have at all.** A+B's
machine-spanning family goes **36 -> 144, a 4x increase.**

⇒ DERIVED: whole-H6 seams give mode B **one family per carrier loop, evenly** — the
structure I had reported as B's signature without knowing it depended on the seam choice.

⛔ **This is the THIRD thing my "changes nothing" was wrong about.** It held for order,
cycle census, node share, sheet-return order and the H30 projection — five invariants I
checked — and I generalised from those five to *all* properties. It failed for right-H6
equivariance (§4b) and now for reach distribution. **Checking five invariants is not
checking the object.** Name the axis you measured.

## 7b. Reproducibility — the script now exists

Every mathematical claim in §1-§6 is reproduced by **`analysis/verify_216.py`**, which reads
only the model tables (hashes in `checkpoints/PROVENANCE.md`) and runs all eight checks for
all three modes against either seam set:

```bash
  python3 analysis/verify_216.py                                   # whole-H6 seams
  python3 analysis/verify_216.py --seams /path/to/seams4.json      # the clock-orbit control
```

⚠ Until `061250Z` these results came from shell heredocs that were not saved. The reporting
contract asked for script paths and I had none. That is now fixed.
