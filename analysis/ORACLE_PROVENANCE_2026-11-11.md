# M16 RTL oracle selection — audit repair and provenance

**Date:** 2026-11-11. **Scope:** verification tooling only; no changes to the RTL, bitstream, source seeds, hardware capture, routing, or mathematical definitions.

## Why this repair exists

M16 used the corrected forward cell `rtl/cell6_fwd_inj.sv`. The previously committed `analysis/check_dump.py` called `perm_from_rtl.build()` without specifying its cell file. That default is `cell6_inj.sv`, the historical implementation. Therefore a bare invocation of the published checker did not reproduce the M16 forward score, even though the complete M16 capture and corrected RTL were already committed.

## Implemented in the repository

* `analysis/check_dump.py`: `--cell cell6_inj.sv|cell6_fwd_inj.sv` explicitly selects the RTL source; the historical default remains unchanged for old reports.
* The selected source is used by **both** `expected()` and `orbit_len()`, including injection-mode verification. No silent switch back to the historical permutation.
* Output records the selected cell name and **SHA-256 over the cell source bytes**.
* Optional `--require-rtl-sha256 HEX` stops before scoring when source provenance differs.
* `analysis/test_check_dump_oracles.py` is a standard-library regression test for the full M16 dump, the forward score, the historical negative control, the planted corruption positive control, selected-file output, and a fingerprint mismatch.

## Reproduction

From the checkout root:

```sh
python3 analysis/test_check_dump_oracles.py

# Positive forward oracle:
python3 analysis/check_dump.py \
  reports/v02/216inj_FWD_silicon_RUN9_FULL_070435Z.txt \
  --cell cell6_fwd_inj.sv

# Negative control (M16 forward dump against the old layout):
python3 analysis/check_dump.py \
  reports/v02/216inj_FWD_silicon_RUN9_FULL_070435Z.txt \
  --cell cell6_inj.sv

# Pin the source for another investigator after copying the printed sha256:
python3 analysis/check_dump.py \
  reports/v02/216inj_FWD_silicon_RUN9_FULL_070435Z.txt \
  --cell cell6_fwd_inj.sv --require-rtl-sha256 THE_64_HEX_DIGITS
```

**Expected positive:** `TICKS_DONE=9`, all 25,920 coordinates present, forward score `25920/25920`, planted corruption control FIRED. **Expected negative:** historical score `25668/25920` (252 visible differences). Historical invocation is intentionally a failed comparison, not a broken checker. Both RTL permutations are bijections, but their cycle censuses differ: historical `{30:648,180:36}`; forward `{30:540,90:36,180:36}`.

## Source ledger for the independent reconstruction

The original source files fetched before the repair were:

| Artifact | GitHub blob SHA |
|---|---|
| `analysis/check_dump.py` (before repair) | `22d85d3c2acf28a69a19e04a464eec640732cd00` |
| `analysis/perm_from_rtl.py` | `a4564ccc53d0d9612862038f5d3a153865024d14` |
| `rtl/cell6_inj.sv` | `757e9bf70bf7e134aecf189e2f0b31a3fcdb189d` |
| `rtl/cell6_fwd_inj.sv` | `b3dd431d3f6f8cdbee7078b5c7d64dbb19a1e775` |
| `reports/v02/216inj_FWD_silicon_RUN9_FULL_070435Z.txt` | `5b689c59a21983c1f6b3347ed2addd7970c19026` |

Checker patch commit: `55ca7f16f585cb3f5e1764593dddb5ab586ea0da`.

An **independently authored JavaScript RTL parser / iterative pull-permutation oracle** compared each node in the committed capture and reproduced both scores. Its audit measured 1,296 distinct one-step destination maps (5% of all coordinates), while the nine-tick initialized label comparison differed on only 252 nodes. The initial 7-bit seed is not a unique address watermark for every node; this is a measurement visibility limit, not an error in the RTL.

Further independent comparison found that the two full permutations have equal 90th powers, so a 90-tick run would not distinguish them regardless of payload values. M16's nine-tick capture is therefore a meaningful discriminating case.

**Execution distinction:** the independent JavaScript parser *was executed* against the committed RTL and full dump. The Python regression test file is committed for checkout-side execution; this audit's connector environment cannot run a command inside the private repository, so do not represent that Python suite as independently executed here.

## Compatibility and limitations

This patch **does not** embed a cryptographically authenticated bitstream-to-source manifest in the hardware capture. SHA-256 recorded by the checker identifies the *selected source file*, not proof that that exact file was used to build the flashed FPGA. To establish that stronger provenance, record the selected `CELLSRC`, the source digest, implementation checksum, bitstream digest, and board programming log together at build/programming time.

Other historical silicon milestones are untouched; neither M13–M15 nor the forward M16 result is reinterpreted by this tooling repair.
