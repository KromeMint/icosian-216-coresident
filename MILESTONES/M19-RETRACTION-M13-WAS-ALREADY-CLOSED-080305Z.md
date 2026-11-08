# M19 — RETRACTION: THE M13 "HAZARD" WAS ALREADY CLOSED BY M16

**`080305Z NOV 26`** · branch `arch/clock-familial`
⇒ **Corrects M18 and four other artifacts. M18 is left intact as the record.**

## WHAT I GOT WRONG

Five times this watch I reported a live hazard:

> *"the generator and the silicon disagree — regenerating the cell would put a different
> permutation on the chip than the one verified there."*

**It is false.** M16 (`070440Z`) **routed and programmed `cell6_fwd_inj.sv`** — orbits
`{30:540, 90:36, 180:36}`, verified **25,920/25,920** at a register-verified 99.999 MHz, with
the OLD oracle failing on **252 nodes** as the negative control. Bitstream
`reports/v02/top_216inj_FWD_070427Z.*`.
⇒ **`cell6_inj.sv` IS SUPERSEDED. The generator and the silicon AGREE. There was never a gap.**

Carried the error into: two bell reports, commit `85aed44`, `arch/orbit_emit_check.py`'s
header, `arch/seam_contrib.py`'s oracle, memory
`the-orbits-reproduce-the-silicon-and-60-percent-is-free.md`, and M18's "still open".

## ⛔ THE CAUSE, which is the part worth keeping

**The correction was in `00 WORK ORDER 061505Z.md` in plain text, and the bell orders me to
read that file every bell.** I read it with `grep -E '^\s*(##|\*\*)?\s*T[0-9]|CLOSED|DONE'` —
pattern-matching state markers — and never opened the entry. The entry's first line says
*"THE INTENDED PERMUTATION IS ON SILICON."*

⇒ **Same shape as the census error from two bells earlier: I checked a SUMMARY of the thing
instead of the thing.** A grep over a document is to that document what a cycle census is to
a permutation. Both are projections, both can be equal across different objects, and I used
both to decide identity.

## ⚑ WHAT THE CORRECTION BOUGHT — two results better than what I claimed

**1. The orbit form reproduces WHAT IS ON THE CHIP, not merely the generator.** Re-pointed at
`cell6_fwd_inj.sv`: write map **identical**, export map **identical**. That is strictly
stronger than the claim in `85aed44`.

**2. The old cell's asymmetry IS the M13 defect, visible from outside.** Seam contribution,
node-by-node:

| cell | en4-off | en3-off | both-off | |
|---|---|---|---|---|
| **`cell6_fwd_inj.sv`** (silicon) | 2,592 (10.00%) | 2,592 (10.00%) | 5,184 (20.00%) | **SYMMETRIC** |
| `cell6_inj.sv` (superseded) | 2,592 (10.00%) | **1,296 (5.00%)** | 3,888 (15.00%) | en3 is **HALF** |

M13 recorded *"SEAM3 import dead"* in the old cell. **Half the contribution is what a
half-wired seam looks like from the outside** — and the silicon is symmetric. **M16's fix is
confirmed by a measurement I did not plan.**
⛔ The 10/5/15 figures in commit `77d7787` and `arch/seam_contrib.py` were measured on the
superseded cell and are **corrected to 10/10/20** here.

## WHAT CHANGED IN THE TREE

* `arch/seam_contrib.py` — oracle is `cell6_fwd_inj.sv`; the superseded cell is kept as a
  **named negative control**, with the M13 asymmetry stated.
* `arch/orbit_emit_check.py` — hazard language removed, oracle repointed, and a check added
  that **pins the two cells apart** so they cannot be confused again.
* Both still pass. Full suite: `=== ALL SIM CHECKS PASS ===`.

## UNCHANGED AND STILL TRUE FROM M18

`manip_stack` 13,537 LUT / 19,579 FF / 0 DSP / 0 BRAM / 0 SRL, WNS +6.653, WHS +0.109,
**298.775 MHz**, FF gate **1.0000**. `weld_diff` 55 LUT / 0 DSP / 1.069 ns.
⛔ Still no place-and-route, no bitstream, no device run for any branch RTL.
