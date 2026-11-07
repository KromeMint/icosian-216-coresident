% IAM — THE WELD IS A SCHEDULE, NOT A COMBINER ELEMENT
% work-order item 5 · the F/I weld's `valid=NO` is a result about the wrong question
% `071510Z NOV 26` · KromeMint/icosian-216-coresident · M17

# The result

`~/Desktop/coresident_sim/COMBINER_PRINCIPLES_RESULTS.txt` reports the F/I weld at
**`valid=NO` for 1+1, 3+3 and 36+36** — open at every scale tested, and the last item on the
work order. **It does not need a combiner element.** Measured, on both candidate seams:

```
his "Cinv" IS the true inverse (g5bar.q.g6bar == C^-1)      TRUE, 120/120
A -> B  (= C(SERV) -> Cinv(SERV)) is a CONSTANT LAG of 28    TRUE
Q8   : C^t(S) == Cinv^(-t)(S)  for t = 1..6                  all TRUE
SERV : C^t(S) == Cinv^(-t)(S)  for t = 1..6                  all TRUE
```

⇒ **The weld closes whenever `t + s ≡ 0 mod 30`.** On the carrier that is 30 clean channels
with **zero** off-diagonal agreement; with the 1080 clock it is 1,080 channels on the full
`120 x 1080 = 129,600` state space — which is exactly the zero-residual test count in the
magnitude lab.

# Why the original search had to fail

His section (1) asks: *is the same-fiber pairing `A[k] -> B[k]` a **constant group multiply**?*

```
left-mult g candidates : [7, 106]                  constant? False
right-mult g candidates: [4, 5, 7, 102, 104, 105]  constant? False
```

**The tick is TWO-SIDED — `C(q) = g5 · q · g6`.** A one-sided multiply, left or right, cannot
express it, so a search over single group elements was guaranteed to return False. The
relationship is not a multiply at all; it is a **lag**, and it is constant at **28** (`= C^-2`,
since `A = C(SERV)` and `B = C^-1(SERV)`).
⚑ His `A` and `B` lists reproduce exactly from an independent parse of `machine_init.hex` +
the RTL's g5/g6, so the data was right and only the question was wrong.

# Why `valid=NO` is true as stated and still not a blocker

`A ∪ B` is **not closed under the tick** — 16 nodes for Q8, 24 for SERV, and the tick carries
them out of the set. So a weld defined as *a fixed set of nodes* cannot close, which is what
`valid=NO` correctly reports. The lag formulation never asks the set to stay put: it asks the
two arms to agree at **complementary phases**, and they do, always.

⇒ **That is the difference between welding a seam and scheduling a meeting.**

# What this does NOT claim

⛔ Section (2)'s *"antipode(A)==B? False"* is the same shape — the relationship is a lag, not a
reflection — but I have **not** re-tested section (2) directly.
⛔ Section (4) stands independently and is the useful part of the original file: by its own
criterion the fold's seam is the **Q8 nodes** (8/8 sigma-fixed) rather than the H6 service
fibers (4/12). ⚠ **But the weld closes on BOTH seams** (6/6 each), so the seam choice is not
what was blocking it.
⛔ Nothing here is an RTL, area, timing or power measurement. `rtl/dipole_cert.sv` already
computes a two-arm residual with *"no reference arm, no stored copy"* and **has never been
instantiated**; that remains the open build.
⛔ And the `x+x` case is real: of the three ways two ladder points can meet
(adjacent / equal / inverse), **equal needs two ladder terms** (`2 = φ^-2 + φ^1`), and
1+1, 3+3, 36+36 are all the equal case. The schedule does not remove that; it removes the
need for a combiner *element* to implement the pairing.
