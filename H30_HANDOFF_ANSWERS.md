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

OBSERVED: **H6 alignment makes no difference to order, cycle census, node share or
midpoint behaviour.** DERIVED: the structure is set by **which index a seam advances**
(plate / cell / group / block) and is indifferent to which disjoint slots carry it. This is
a **negative result on my own expectation** that alignment would matter.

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
