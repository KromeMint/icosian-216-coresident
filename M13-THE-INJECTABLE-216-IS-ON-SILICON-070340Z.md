# M13 — THE INJECTABLE 216 IS ON SILICON AND MATCHES THE RTL 25,920 / 25,920

**Stamped `070340Z NOV 26`** · `top_216inj_holdfix3.bit` on AMD Kria KV260 `xck26`
Raw: `reports/v02/216inj_silicon_RUN9_FULL_070335Z.txt` · oracle: `analysis/perm_from_rtl.py`

## The result

```
commanded run_n = 9      ticks_done read back = 9      (fabric sequencer, not host timing)
silicon reads            = 25,920
RTL-PARSED ORACLE match  = 25,920 / 25,920  =  100.000 %
```

**Every node of the A+B coresident 216 with injection, on the physical part, at an exactly
commanded tick count, agrees with an oracle parsed from the RTL.**

## Gates, all passing

```
"All user specified timing constraints are met."
WNS  +5.308   TNS 0.000   0 failing of 367,180
WHS  +0.010   THS 0.000   0 failing of 367,164     (hold-violating paths 116 -> 0)
FF    184,555 / 181,440 = 1.0172   nothing pruned
SRL 0 · DSP 0 · CLB LUTs 70,708 (60.37%) · F7/F8 21,168 / 10,584
```
⚠ **TWO FIGURES MOVED OFF ZERO and I am not burying them:** the hold fix took
`LUT as Memory` **0 → 20** and `CARRY8` **0 → 9**. `GATE_SRL_COUNT` is still 0 so the 20 are
DistRAM rather than shift registers, but both were zero before and both are treated as invariants
in the record. Cause: the LUT route-thru insertion during hold repair.

## How hold was actually closed — three attempts, two of them mine being wrong

| attempt | method | result |
|---|---|---|
| `holdfix.tcl` | `set_clock_uncertainty -hold 0.100` + `route_design -preserve` | **no-op.** 116 → 116. `-preserve` preserves the routing that must CHANGE. |
| `holdfix2.tcl` | `phys_opt_design -directive ExploreWithAggressiveHoldFix` at 15 ns | 116 → 115. One net, one LUT, **WHS gain 0.000**. |
| `holdfix3.tcl` | **relax 15 ns → 20 ns, then the same directive, then `route_design`** | **116 → 0.** WNS 0.308 → 5.308, WHS −0.056 → **+0.010** |

⇒ **The hypothesis that worked was not the one I stated.** I predicted that relaxing the clock would
let `phys_opt` spend setup margin on hold inserts — but `AFTER_PHYSOPT` still read
`WHS −0.056 / 115 paths` **with 5.3 ns of slack available.** phys_opt did not use the budget.
**`route_design`'s own hold phase did**, once it had room. The budget mattered; my account of which
tool would spend it was wrong.
⚑ And slowing the clock does **not** make a hold violation smaller — hold is frequency-independent.
It changes what the *tool* can afford to insert. Those are different claims and I conflated them
earlier in the watch.

## ⛔⛔ AND THE ORACLE IS NOW PARSED FROM THE ARTIFACT — which corrects M09

`analysis/perm_from_rtl.py` builds the permutation by reading `cell6_4.sv` and reproducing
`always_comb` **last-assignment-wins** semantics. With that, measured:

```
nodes with a driver   : 25,920 / 25,920      undriven: 0
distinct sources used : 25,920               read more than once: 0
IS IT A BIJECTION?    : TRUE
```

⇒⇒ **M09's "half-wired and lossy" was WRONG. The 72 discarded writes per cell were REDUNDANT:**
the surviving 720 writes still cover all 720 destinations from 720 distinct sources. **The machine
loses no information — it computes a DIFFERENT valid permutation.**

```
SILICON  (from cell6_4.sv):  cycles {30: 648,         180: 36}   684 orbits   order 180
INTENDED (JSON model):       cycles {30: 540, 90: 36, 180: 36}   612 orbits   order 180
differ on 1,296 of 25,920 nodes = 5.00%
```

⇒ **The silicon machine has NO 90-CYCLES.** The intended 36 orbits of length 90 (3,240 nodes) are
redistributed into 108 extra 30-cycles. Order and bijectivity survive; the orbit structure is
impoverished — and the 90-cycles were exactly the ones carrying the *"same local quaternion,
different plate"* midpoint property from Part 4.

### The corrected statement of the defect
| claim | status |
|---|---|
| M09: 72 double-writes per cell, `s3_in` dead, Vivado silent | **STANDS** |
| M09: "organization A is half-wired", lossy | ⛔ **WRONG** — the result is a bijection |
| the built machine differs from the designed one | **STANDS** — 5.00% of nodes, and all 90-cycles gone |
| `gen_cell6.py` emits the intended permutation cleanly | **STANDS** — 720/720, 0 doubles |
| the silicon is exactly what its RTL says | **PROVEN** — 25,920/25,920 |

⛔ **THE RULE, now paid for twice:** M09 cost a bitstream, a programming cycle and a
25,920-coordinate dump to find, because the model was never parsed from the artifact. With
`perm_from_rtl.py` the same comparison is a one-second script — and it is what turned "half-wired"
into "a different bijection, missing the 90-cycles."

## Reproduce
```
xsdb silicon/scripts/bringup.tcl                     # isolation FIRST
PLMHZ=50 xsdb tcl/setpl.tcl                          # then the clock (bringup resets it to 5 MHz)
HWMODE=run RUNN=9 BIT=...holdfix3.bit LTX=...holdfix3.ltx \
  OUT=dump.txt PLATES=216 SLOTS=120 vivado -mode batch -source tcl/hw_console.tcl
python3 analysis/perm_from_rtl.py                    # the oracle, parsed from the RTL
```
