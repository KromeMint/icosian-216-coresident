# HAILO Technical Handoff — Candidate Multi-Sheet H30 Scale Carriers

**Status:** Hypothesis / analysis request. **Do not modify the currently running builds or tests to pursue this.**
**Scope:** Interpret the existing 216-plate permutation's 30-, 90-, and 180-cycles in the context of the Prime Framework / 600-cell icosian geometry. No new RTL, no imported payload movers, no DSP arithmetic.

## 1. Observed results reported by HAILO

The current three-mode topology census was reported as:

| Mode | Permutation order | Orbit census | Antipodal fold report |
|---|---:|---|---|
| A: SEAM1 + SEAM3 | 180 | 432 × 30; 72 × 180 | 30-cycles pass at 15; 180-cycles fail antipode at 90 |
| B: SEAM1 + SEAM2 + SEAM4 | 30 | 864 × 30 | All 30-cycles pass at 15 |
| A+B: all four seams | 180 | 540 × 30; 36 × 90; 36 × 180 | 30-cycles pass at 15; 90-cycles pass at 45; 180-cycles fail antipode at 90 |

All three modes were reported bijective. These are provided measurements, not independently reproduced here.

**Critical accounting correction:** In the combined A+B mode:

- 540 × 30 = **16,200 nodes (62.5%)**.
- 36 × 90 = **3,240 nodes (12.5%)**.
- 36 × 180 = **6,480 nodes (25.0%)**.
- Total **25,920** nodes.

Thus the 180-cycle population represents **25% of node positions** (although only 36/612 ≈ 5.9% of the *number of cycles*). The fold-compatible 30- and 90-cycle populations comprise 19,440/25,920 = **75% of node positions**, not 94%.

## 2. Relevant established single-carrier mathematics

- The 600-cell's 120-element binary icosahedral carrier has four H30 tick orbits of length 30 under the chosen operator `C(q) = g5 · q · g6`.
- For the native single-carrier tick, `C^15(q) = −q` and `C^30(q) = q`.
- The chosen tick factors into commuting left/right group actions of orders 5 and 6; the 30-step synchronized period follows from `lcm(5,6) = 30`.
- The carrier also contains an H6 fiber system (20 six-vertex fibers) transverse to the four H30 loops. These are geometry facts, **not** a demonstrated identification of the new inter-plate 180-cycles with H6 fibers.
- Prior Prime Framework work distinguishes local clock trajectories from symmetries between clock arrangements and from two-sided (left/right) quaternion actions.

## 3. Hypothesis: longer cycles as coverings of H30

A coupled full-machine state can be indexed as `(p,q)` where `p` is a plate location and `q` is a local 600-cell carrier label.

**Hypothesis H1 (must be checked):** the quotient/projection of the A+B permutation onto the local quaternion label follows the same native tick even when the complete plate-and-label orbit lasts 90 or 180 steps:

`project_q(P^t(p,q)) = C^t(q)`.

If H1 is true for a selected orbit, every 30 ticks the local quaternion label returns, while the **plate index may change**. The resulting complete orbit can be a multi-sheet covering of the 30-clock.

Predictions under H1:

| Full orbit length | After 15 ticks | After 30 ticks | At half of full orbit | Full return |
|---|---|---|---|---|
| 30 | local `−q` | local `q` | `t=15`: `−q` | `t=30` |
| 90 | local `−q` | local `q`, perhaps on another plate | `t=45`: local `−q` | `t=90` |
| 180 | local `−q` | local `q`, perhaps on another plate | `t=90`: local `q` | `t=180` |

This would naturally explain why 90-cycles have an antipodal half-return (45 mod 30 = 15) while 180-cycles lack that specific antipodal halfway signature (90 mod 30 = 0). This is **not evidence that the 180-cycles have no involution**. Every even-length cycle has a fixed-point-free midpoint action on its own cycle; its action need not be the original quaternion antipode.

A 90-cycle could imply a 3-step return permutation on the plate-sheet coordinate sampled at successive 30-tick intervals; a 180-cycle could imply a 6-step return permutation. These are **testable hypotheses**, not established physical extra clocks or H6 identification.

## 4. Exact checks on the existing models (no RTL redesign)

1. Select representative seeds and, preferably, exhaustively all 90- and 180-cycle members in A+B.
2. For each `x=(plate,slot)`, compute `P^t(x)` and record `(plate,slot)` at `t = 0, 15, 30, 45, 60, 75, 90, 120, 150, 180` as applicable.
3. Construct/lookup the native single-plate `C(slot)` table. Test **for every tick and every member**, not just sample nodes, whether `slot(P(x)) == C(slot(x))`. Count failures and locate them by seam and loop family.
4. If that strict equality fails at seam crossings, test whether there is a **well-defined alternative local projection, conjugacy, gauge relabeling, or section** that makes a commuting diagram. Do not assume such a map exists, or patch the permutation to force one.
5. For each orbit, inspect the map `P^30`: whether it changes only plate, how many distinct plate locations appear, and its order restricted to that orbit. Record the exact sequence of visited plates and which seam transition changes sheets.
6. Test `P^45` on 90-cycles and `P^90` on 180-cycles against **three distinct predicates**: (a) exact same full state, (b) same local quaternion with a different plate, (c) quaternion antipode with a possibly different plate. Do not collapse these into one notion of 'fold'.
7. Compare these results with the existing H6 fiber and left/right chirality structure, checking explicit node maps and action commutation. A matching factor 6 is not by itself proof of identity with H6.
8. Repeat diagnostics for A, B, and A+B. Preserve each topology's actual edge sets and distinction between data trajectory, adjacency reachability, and information readout.

## 5. Interpretive outcomes

- **H1 confirmed:** 90/180 are mathematically multi-sheet lifts of H30 under a measurable projection. Investigate whether sheet permutations match an existing H6 group action or only a new, derived inter-plate cyclic action.
- **H1 fails but an alternative commuting projection exists:** record its explicit map; the longer cycles may be *twisted* lifts or inter-plate holonomies.
- **No suitable projection:** treat the longer orbits as distinct composite permutation dynamics. Do not label them 'broken' solely because their midpoint is not the ordinary local antipode.

**Do not claim** the larger loops automatically provide independent arithmetic, extra hardware-free storage, an electromagnetic effect, or performance gains. Those require separate verification.

## 6. Reporting contract

Return a concise table for each orbit population with: length; count; node share; local-label projection pass/fail; `P^30` sheet map and order; midpoint behavior; seam crossings; and exact failing counterexample(s). Include reproducibility references (script paths, input model hash, current git commit) and classify statements as OBSERVED / DERIVED / HYPOTHESIS.

**Standing architectural constraints:** Preserve the user's specified 36×6 and 6×36 co-resident organizations and the existing 216-plate native string-quaternion/golden-arithmetic build. This note is an analysis aid while testing continues—not a license to substitute other nested structures or synthesize a different machine.
