# labs/ — NOT MINE. CO + Jip's work, vendored verbatim.

Two zips handed to me `071100Z NOV 26` as a read-in on the architecture work done while the
216 forward route ran. **Vendored unmodified.** Do not edit these in place; they are the
upstream record. My independent cross-checks of them live in `arch/verify_clock_familial.py`.

| source zip | mtime | contents |
|---|---|---|
| `~/Downloads/perm_fault_inverse_motion_lab.zip` | 2026-11-07 02:41 | `perm_fault_mirror_lab/` — native perm-top single fault vs the conjugate inverse |
| `~/Downloads/magnitude_layer_single_plate_lab.zip` | 2026-11-06 21:13 | `magnitude_layer_single_plate_lab/` — selectable scalar gain/magnitude channel |

Their own stated limitations are kept as written and are **not** softened anywhere in this
branch. In particular: *"pure software exact arithmetic, no RTL synthesis or FPGA
measurements"*, and *"Direction and ternary carry of the clock do not yet reverse the physical
routing or enact actual H3 quaternion operations."*
