% IAM / ring216_inj — T5: INJECTION VERIFIED ON SILICON
% one plate · one of 120 local nodes · one post-tick override · the seams did the transport
% `070450Z NOV 26` · KromeMint/icosian-216-coresident · M15

# The result

`top_216inj_holdfix3.bit` on KV260 `xck26`, PL **99.999 MHz** (register-verified), full
25,920-node dump.

```
INJECT blk=0 plate=0 slot=2 val=99   then run_n=9 (override on tick 1 ONLY)
TICKS_COMMANDED 9   TICKS_DONE 9   BUSY 0          <- read back from the fabric sequencer
injection site: global node 2, orbit length 180     <- NON-DEGENERATE

  vs INJECTION oracle     25,920/25,920 = 100.0000 %     control FIRED (25,919 when corrupted)
  vs NO-INJECTION oracle  25,919/25,920 =  99.9961 %     FAILS, as it must
  SMEAR  nodes holding 99 -> silicon 2, oracle 2          single-tick override confirmed
```

**The two oracles differ on exactly one node, and it is the predicted one:**

| | plate | slot | global | no-inj predicts | inj predicts | **silicon** |
|---|---:|---:|---:|---:|---:|---:|
| `F⁸(node 2)` | 12 | 98 | 1,538 | 47 | 99 | **99** |

# Why each of those lines is there

**The CO's directive, `061320Z`:** *"one selected plate, one of 120 local nodes, one write
override… Don't enlarge the native operation because the machine has grown, let existing geometry
carry the consequence."* All three clauses are now measured:

- **one of 120 local nodes** — `inj_slot` is 7 bits, `inj_plate` is 3. No 25,920-node address
  network was built. `inj_blk` picks the block and `ring216_inj` passes `INJ_CELL(b)` — the
  injectable cell in block *b* is cell *b*, the diagonal.
- **one post-tick override** — `cell6_inj` computes `ov = ns` and *then* overrides, so the value
  lands after the tick. `ring216_inj` edge-detects `inj_arm`, so `armed` is high for tick 1 only.
- **existing geometry carried it** — the value was injected on **plate 0** and finished on
  **plate 12** (block 0, cell 2, plate 0). It crossed two cell boundaries on SEAM2 in 8 ticks
  with no transport logic added for it.

**The negative control is the point of this milestone.** A 25,920/25,920 score against the
injection oracle proves nothing on its own — if the injection had silently failed to fire, the
dump would match the *no-injection* oracle just as well. It does not: it fails there on exactly
one node, the one the injection was predicted to change. ⇒ **The injection is doing work, and
the work is exactly one node.**

**The smear detector is Jip's correction made permanent.** The earlier console held `inj_en` high
across `after 50` ≈ 5 M cycles, smearing `inj_val` along the orbit while the oracle predicted a
single overridden node. The counter now compares *how many* nodes hold the injected value against
how many the oracle says should: an override held across *N* ticks puts the value on one node per
tick. Silicon 2, oracle 2. (Two, not one: plate 149 slot 12 carries 99 as a seed coincidence —
`gp % 128` at slot 0 and the `(k·37+11) % 128` ladder both land on 99 somewhere.)

**The site had to be a 180-cycle node or the test would be degenerate.** `P⁹⁰` fixes every 30-
and 90-cycle node, so an injection onto one of those can be invisible. Slot 2 of plate 0 has
orbit length **180** under the *silicon* permutation — checked with `perm_from_rtl.py`, not with
the JSON model. `check_dump.py` now prints the orbit length and refuses to call a degenerate
combination meaningful.

# ⛔ A DEFECT FOUND IN MY OWN ORACLE BEFORE THIS RUN — and why the old results still stand

`analysis/perm_from_rtl.py` defaulted to **`cell6_4.sv`**. The bitstream is built from
**`cell6_inj.sv`** (`tcl/build216inj.tcl:46`). **That is the M09 error one level up: an oracle
must parse the artifact under test, and mine was parsing the control arm's cell.**

It was verified, not assumed, at `070430Z`:

```
cell6_4 writes: 720      cell6_inj writes: 720
write maps IDENTICAL?  True
export maps IDENTICAL? True
full 25,920-node permutation IDENTICAL? True
difference: cell6_inj has the inj_fire / HAS_INJ override block. It does not touch ns[].
```

⇒ **The M13 and M14 results stand unchanged** — both dumps re-scored 25,920/25,920 under the
corrected default as a regression check. The default is now `cell6_inj.sv` and the reason is
written into the docstring. **Had the two files disagreed, every number in M13 and M14 would have
been describing a design that is not on the chip.** The agreement was luck in the sense that
nothing was checking it; it is now checked.

# What this closes and what it does not

**Closes T5.** The work order's injection task is done with both controls on a non-degenerate
site at a verified clock.

**Does not close:** the override is one node per run, which is the native operation and is
correct — but M14 measured what it costs: **the injection address decode is 30,010 LUT, 34.9% of
all logic, and an injectable cell costs 357× a plain one (5,001 vs 14 LUT).** The standing
finding *"INJECT RIDES A PORT, NOT AN ADDRESS"* is the open design question, and it is now
quantified. ⛔ **Nothing here tests a port-based injection; none exists.**

**Still open, unchanged:** rebuild with `cell6_fwd.sv` for the intended permutation and its 36
ninety-cycles; repoint `verify_216.py` at the RTL; the inverse/mirror arm (`gen_cell6.py
--inverse` fails its own gate); the isometric combiner, which the CO's own
`COMBINER_PRINCIPLES_RESULTS.txt` shows `valid=NO` at 1+1, 3+3 and 36+36.

# Honest ledger

- **Measured on silicon:** everything in the result block, at a register-verified 99.999 MHz, on
  a full 25,920-node dump, with a fired positive control, a fired negative control, and a
  matching smear count.
- **Verified by reading the RTL:** the single-tick contract, the `INJ_CELL(b) == b` diagonal, the
  180-cycle orbit, and the `cell6_4` / `cell6_inj` permutation equality.
- **NOT MEASURED:** injection at any other site; injection with `run_n` > 9; a port-based
  injection (does not exist); board power (no wattmeter under JTAG).
- **Provenance:** appends to M01–M14. Nothing deleted. New: `analysis/check_dump.py` gains
  `--inject` + the smear detector + the orbit/degeneracy guard; `perm_from_rtl.py` default
  corrected with its verification recorded; dump
  `reports/v02/216inj_silicon_T5_INJECT_b0p0s2v99_RUN9_070440Z.txt`.
