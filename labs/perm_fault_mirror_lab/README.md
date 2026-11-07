# Native perm-top single fault against conjugate inverse 600-cell

All experiments use immutable single-plate native maps `C`, `M`, `J`, and `NEG` from the earlier clean 600-cell model. No sieve or 216-plate seam routing. `model.json` contains exact permutations and 4D projection coordinates; motion drawing is a 2D projection.

## Physical / logical rules
- Left reference follows `C(q) = g5 q g6` as a native permutation of 120 slots.
- Right mirror follows `M^-1`, with conjugate index mapping `J`; exact identity: `M^-1(J(q)) = J(C(q))`.
- Both state banks start with corresponding payloads. Only the right bank receives one **post-tick override**: at tick 1 set destination `J(site)` to 127, then permit ordinary routing.
- This simulates a **7-bit payload fault** rather than changing the unit quaternion geometry or the permutation graph. The injected payload `127` is outside the seed label range 0..119.
- An untouched left comparison sees exactly one mismatch at tick t, position `J(C^(t-1)(site))`. The opposite antipodal node `NEG[position]` remains unchanged.
- Negative control: inject the identical value into both conjugation-related destinations; differential comparison is zero for all ticks even though **both** banks are perturbed.
- Shared 1080 temporal clock phases are labels only; the native physical permutation closes at 30 steps. Direction and ternary carry of the clock do not yet reverse the physical routing or enact actual H3 quaternion operations.

## Checks performed
- Every one of 120 injection sites, for 30 steps, one-sided and co-injected: **7,200 step assertions passed**.
- Selected node 13, right injection destination 32: 1,080 steps one-sided, then 1,080 steps co-injected: **2,160 step assertions passed**.
- Antipodes remain unmodified during one-sided injection.

## Reproduce
Run `python3 test_fault.py`, view `fault_trace.csv`, open `fault_motion.html` locally in a browser. Source `build_html.py` rebuilds the HTML.

## Next variant (not claimed tested)
A true injected *quaternion rotation or component perturbation* would require defining an action on the payload and measuring exact golden-coefficient residuals. A simple one-hot replacement does not demonstrate physical wave spreading, magnetic effects, or multi-node propagation.
