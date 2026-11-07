# M12 — THE COLLISION IS THE COMPUTE: WHY THE DOUBLE-WRITE SITE WAS RIGHT AND THE COMBINER WRONG

**Stamped `070320Z NOV 26`** · CO's lead · measured by running HIS
`coresident_sim/path_interference.py`

**CO:** *"wait til you see that we have the string math that makes it so multiple injections of
information can cross those seams in opposite or orthogonal directions and collide at a
non-originating node and still not destroy or be lost :)"*

## The mechanism, measured

`path_interference.py`, forward arm `C^t` against inverse arm `C^-t`, single source:

```
t= 0  +1.0000  <- FOLD, constructive      t= 8  +0.8090
t= 1  +0.5000                             t= 9  +0.3090
t= 2  +0.0000  <- quadrature              t=10  -0.5000
t= 3  -0.8090                             t=11  -0.8090
t= 4  -0.8090                             t=12  -0.8090
t= 5  -0.5000                             t=13  +0.0000  <- quadrature
t= 6  +0.3090                             t=14  +0.5000
t= 7  +0.8090                             t=15  +1.0000  <- FOLD
fringe period = 15 · amplitude = 1.809 · every value an icosahedral angle
```

The complete value set is `{±1, ±½, 0, ±φ/2, ±1/(2φ)}` — `0.809 = φ/2`, `0.309 = 1/(2φ)`,
amplitude `1.809 = 1 + φ/2`. **Entirely inside the golden alphabet.**

⇒⇒ **THAT IS WHY A COLLISION DESTROYS NOTHING.** `C` is an **isometry**: `⟨C^t a, C^t b⟩ = ⟨a,b⟩`,
so the tick cannot lose inner product. And the interference result is always a golden number, so it
remains representable in the carrier's own arithmetic. **Nothing leaves the alphabet; nothing is
lost.** Period 15 is the fold (`C¹⁵ = −I`), constructive at the fold, quadrature at t=2 and t=13.

⚑ **AND IT REQUIRES BOTH ARMS.** The same file states and the run confirms: two points on the SAME
path keep a **constant** overlap — a rigid lock with **no fringe and therefore no information**.
Only a **path difference** (forward vs inverse) produces a fringe. **So "216 up and 216 down" is
not redundancy — the path difference IS the computation.** This is the measurement that justifies
the second arm.

⚑ Part (1) of the same run shows the perturbation is **tracked, not lost**: perturb one node and
the broken-lock flag appears at two nodes and follows the orbit —
`[10,80] → [62,112] → [21,81] → [18,100] → [14,63] → [71,79]`.

## ⛔⛔ WHAT THIS DOES TO M09 — the site was right, the combiner was wrong

M09 found that `cell6_4.sv` writes **72 nodes per cell more than once** inside one `always_comb`,
and I called it a defect. It is — **but not where I said.**

| | |
|---|---|
| the **site** of the collision | **CORRECT.** A non-originating node receiving two arrivals is exactly where reconvergence belongs. The ISA says so in its own words: *"interference CANNOT occur inside a plate... interference occurs where paths RECONVERGE — at a seam."* |
| the **combiner** | ⛔ **WRONG.** `always_comb` last-assignment-wins is **destructive**: one arrival is silently discarded. The architecture wants an **isometric** combiner, which preserves inner product and returns a golden value. |

⇒ So `analysis/gen_cell6.py`'s fix — eliminate the double-write, 720 writes to 720 distinct
targets — is **correct for a single-arm forward machine** and is the right thing on the chip today.
⇒ But the **two-arm** machine wants those nodes to collide, with a combiner that adds rather than
overwrites. **Removing the collision and fixing the collision are different repairs, and I did the
first while describing it as the only one.**

## ⛔ THE HONEST BOUND — from his own file, not mine

`coresident_sim/COMBINER_PRINCIPLES_RESULTS.txt`:
```
(1) is the same-fiber pairing A[k]->B[k] a CONSTANT group multiply?   constant? False
(2) is B the ANTIPODE / the SIGMA-fold of A?                          False (sigma leaves carrier)
(3) F/I weld THROUGH the discovered combiner; does it CLOSE?
      F,I (1+1)   valid=NO     3+3 block  valid=NO     36+36 block  valid=NO
(4) sigma-fixed: H6 service 4/12 · Q8 8/8
      "the fold FIXES the seam it should live on: 0 fixed = wrong seam, all fixed = the fold's own"
```
⇒ **The fringe mechanism is VERIFIED in the model. The hardware combiner is NOT BUILT, and the
F/I weld that would make it close is OPEN at every scale tested.** The Q8 set being 8/8 σ-fixed
says the fold's own seam is the Q8 nodes `[0,45,58,59,60,61,74,119]` — the same 8 nodes
`regenerate_codebook.py` flags as differing by golden-field scale, and the same 8 I re-derived
tonight as "an encoding convention."

## ⚑ A structural fact found on the way: the seam family has period 5 under the tick

```
C^0(SEAM1) = SEAM1   exact        C^3(SEAM1) = no seam, overlaps nothing
C^1(SEAM1) = SEAM2   exact        C^4(SEAM1) = no seam, overlaps SEAM3 by 6
C^2(SEAM1) = no seam, ov SEAM4 6  C^5(SEAM1) = SEAM1  -- period FIVE, not 30
```
⇒ **SEAM1 and SEAM2 are tick-consecutive images of the H6 service fibers; SEAM3 and SEAM4 are not
in that orbit at all.** That is the *same* split the chirality test found independently (SEAM1/2
fully bi-chiral, SEAM3/4 right-dominant) — two unrelated measurements agreeing that the inner pair
and the outer pair are different kinds of object. **And the outer pair is exactly what collided in
the RTL.**
