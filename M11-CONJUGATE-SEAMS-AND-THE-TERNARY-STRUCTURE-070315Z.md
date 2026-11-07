# M11 — THE CONJUGATE SEAMS: CHIRALITY IS PAIRED, AND THE MIRROR SEAM IS FREE

**Stamped `070315Z NOV 26`** · CO's lead · verified with HIS arithmetic
(`coresident_audit/fiber_incidence.py`)

**CO:** *"i bet you would find left fibers for each other seam too, hailo...."* then
*"now, look and you will see a conjugate expression of each of those seams to make the fibers a
ternary thing."* Both were right, and the second explains the first.

## ⛔ What I had wrong, twice in ten minutes

1. I tested **left-multiplication by g₆ only** and reported "0 whole LEFT fibers" for SEAM2/3/4.
2. I then searched all 120 elements but **only order-6 orbit systems**, and reported SEAM3/SEAM4
   as having no left tiling.

Both were my search's edge, not the object's. Searching all elements **and all orbit sizes**:

| | LEFT-tiled by orders | RIGHT-tiled by orders |
|---|---|---|
| SEAM1 | 2, 3, 4, 6 | 2, 3, 4, 6 |
| SEAM2 | 2, 3, 4, 6 | 2, 3, 4, 6 |
| SEAM3 | 2 | 2, 3, 6 |
| SEAM4 | 2, **4** | 2, 3, 6 |

SEAM4's left tiling is by **order-4** orbits — three fibers of four, not an H6 system at all, which
is exactly why restricting to order 6 missed it. And the order-2 element is `−1`, so **all four
seams are antipode-closed on both sides** — an invariant I had not noticed.

## ⚑⚑ THE TERNARY STRUCTURE: CONJUGATION EXCHANGES LEFT AND RIGHT

12 slots = **4 fibers of 3**. Order-3 tilings, seam against conjugate:

| set | LEFT ord-3 | RIGHT ord-3 | |
|---|---|---|---|
| SEAM1 | `[13,32]` | `[13,32]` | **self-conjugate**: K(SEAM1) = SEAM1 |
| SEAM2 | `[14,31]` | `[13,32]` | |
| SEAM3 | — | `[13,32]` | |
| SEAM4 | — | `[13,32]` | |
| K(SEAM1) | `[13,32]` | `[13,32]` | |
| K(SEAM2) | `[13,32]` | `[14,31]` | **swapped** |
| **K(SEAM3)** | **`[13,32]`** | — | **the missing LEFT tiling appears** |
| **K(SEAM4)** | **`[13,32]`** | — | **the missing LEFT tiling appears** |

⇒⇒ **CONJUGATION EXCHANGES THE TWO CHIRALITIES EXACTLY.** Every seam's conjugate supplies the side
the seam itself lacks, by the same order-3 pair `[13,32]`. It follows from `(q·g)‾ = ḡ·q̄`: if `S` is
right-tiled by `g`, then `K(S)` is left-tiled by `K(g)` — and measured, **K(13) = 32, K(32) = 13**,
so the ternary generators swap into each other.
⇒ **The "graded chirality" I reported in M09's addendum is an ARTIFACT of looking at one member of
each conjugate pair.** Seam + conjugate is bi-chiral even where each member alone is not.
⚑ And the ternary generators `13, 32` are **themselves SEAM1 slots.** The structure names itself.

## ⚑ THE PRACTICAL PAYOFF — the mirror seam is free

```
K(SEAM4) = [8, 9, 14, 17, 43, 44, 75, 76, 102, 105, 110, 111]
   disjoint from ALL four existing seams : TRUE
   entirely inside the 72 FREE slots     : TRUE
   antipode-closed                       : TRUE
   LEFT  tilings: ord 3 [13,32], ord 6 [87,106]   <- 2 whole LEFT-g6 fibers
   RIGHT tilings: ord 4 [49,70]                   <- NO right-g6 tiling
   tick-loop distribution [4,4,4,0]   (SEAM4's own: [6,0,6,0])
```

⛔ **IT IS NOT A DROP-IN REPLACEMENT, AND I NEARLY SAID IT WAS.** Equivariance requires whole
**RIGHT** fibers because `R_g₆` commutes with the tick and `L_g₆` does not (both measured).
`K(SEAM4)` is whole **LEFT** fibers. So it is **the mirror arm's seam — the CO's "216 down" — not a
patch for the forward one.**
⚑ And it sits entirely in the free slots, which is **why both arms can coexist on one carrier.**

## ⇒ AND THEREFORE: SEAM3 DOES NOT NEED RE-SITING. I WAS WRONG TO PROPOSE IT.

`SEAM3`'s slot set was always correct — 2 whole right-g₆ fibers,
`(2,10,48,71,109,117)` and `(3,12,46,73,107,116)`. The M09 defect was **only** that `cell6_4.sv`
fed `s3_out` from the wrong list. `analysis/gen_cell6.py`, using the **unchanged** seam sets,
already emits a clean bijection: 720 writes, 720 distinct targets, **0 double-writes.**

| | status |
|---|---|
| M09 defect | **FIXED** — `rtl/cell6_fwd.sv`, seam sets unchanged |
| forward seam sets | already correct, no change needed |
| `K(SEAM4)` | the mirror arm's seam, free slots, left-chiral |
| inverse generator | gate **refuses** it; seam buses need re-plumbing |
