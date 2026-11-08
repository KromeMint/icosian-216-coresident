# M18 — THE CLOCK-FAMILIAL STACK'S FIRST SYNTHESIS

**`080243Z NOV 26`** · branch `arch/clock-familial` · OOC on `xck26-sfvc784-2LV-c`
Script: `arch/synth_stack.tcl` · `VIVADO_MAXTHREADS=1`, `nice 15`, one job (CO gaming)

⛔ **Nothing on this branch had ever been synthesised before this.** Every prior number was
behavioural simulation. This milestone replaces "NOT MEASURED" with bytes — and the first
thing it measured was that three of my own instruments were broken.

## THE NUMBERS

| top | LUT | FF | DSP | BRAM | SRL | CARRY | timing |
|---|---|---|---|---|---|---|---|
| `manip_stack` W=8 NPAIR=6 NTAP=84 | **13,537** (11.56%) | **19,579** (8.36%) | **0** | **0** | **0** | 22 | WNS +6.653 · WHS +0.109 · LL 11 · **298.775 MHz** |
| `weld_diff` (difference form) | **55** (0.05%) | 0 | **0** | 0 | 0 | **0** | comb **1.069 ns**, LL 4 |
| `weld_cert` (inner-product form) | 23 | 0 | ⛔ **23** | 0 | 0 | 4 | comb 12.697 ns, LL 31 |

**`manip_stack` passes every gate.** 298.775 MHz is **2.4× the 216's measured 125 MHz**, at
11.6% LUT and 8.4% FF for the whole six-pair stack.
⛔ OOC synthesis only. **No route, no bitstream, no silicon, no power.**

## ⛔⛔⛔ THREE OF MY INSTRUMENTS WERE BROKEN, AND ONE PASSED A VIOLATION AS CLEAN

1. **`PRIMITIVE_GROUP == DSP` returns 0 in Vivado 2026.1** on a design containing 23
   DSP48E2. My gate printed `DSP=0` and **PASSED the 0-DSP law on a design that violates
   it.** A gate that reads 0 on a violation is worse than no gate — it launders it.
2. **My fix, `REF_NAME =~ DSP*`, read 207** — it matches the *leaf cells* of a DSP48E2
   (DSP_ALU, DSP_MULTIPLIER, DSP_PREADD…), 9 per slice. Correct is `REF_NAME == DSP48E2`.
3. ⇒ **A cross-check against `report_utilization` is now permanent in the script** and it
   caught *both* wrong readings on the same design. It is the only reason this milestone
   does not say "0 DSP, clean."

## ⛔⛔ `weld_cert` WAS WRONG TWICE OVER — REPLACED BY `weld_diff`

* **Synth-illegal**: it formed `Re⟨up,dn⟩` from *runtime* values — 16 twelve-bit products →
  **23 DSP48E2**, against a 0-DSP architecture.
* **Logically weaker than free**: the inner product **ALIASES.** Measured — substituting
  codebook value 60 for 108 at node 0 gives the **identical** meeting `(2,0)`. **It accepts
  a wrong value. It was never a certificate.**

⇒ `weld_diff` tests the **difference**, which is exact (zero difference *is* the static
case), **strictly stronger** (the inner product aliases; the zero test cannot), and **free**
— an OR-reduce, no product. **55 LUT, 0 DSP, 1.069 ns: 12× faster and 8× shallower than the
form it replaces.** It is *conservative* — it rejects some states the inner product accepts —
and that is the correct direction for a weld.
`tb_welddiff`: 23 checks PASS, including the alias control and all 16 lane/limb/arm
positions perturbed one at a time.

## ⛔ `-no_srlextract` WAS NOT OPTIONAL, AND I HADN'T PASSED IT

Without it Vivado inferred **664 SRL cells** from the write chain — violating *"we never used
SRL; it breaks coresidency"* and collapsing registers so the FF count read low. With it:
SRL **664 → 0**, FF **18,260 → 19,579**, LUT **14,201 → 13,537**. The 216 builds pass this
flag; I had not. **It was inference, not pruning** — but it was not the main cause either.

## ⛔⛔ AND MY FF GATE WAS THE WRONG GATE — ratio 0.607 on a CORRECT design

It projected `NPAIR·NTAP·4·W` **twice** (32,256), assuming every pair's every lane is live.
**The design contradicts that by design, so the gate would have fired on good silicon.**
A per-array census accounted for every register **exactly**:

| array | measured | why |
|---|---|---|
| `live` | **8,736** | FLD1 2,688 + FLD2 2,688 + MAG 2,688 + LAG 672 + **FLD3 0** + **SPARE 0** |
| `chain` | **10,744** | 3 pairs × 336 × W = 8,064 + LAG 333 × W = 2,664 + 2 heads = 16 |
| `seen_q`/`push_q`/`t` | 84 / 4 / 11 | |

`FLD3` and `SPARE` **abstain**, so their live arrays are dead and their chains collapse to
the single head register `rd_head` reads. The `LAG`'s upper three lanes are never read
**because a schedule does not advance.**
⇒ The gate now uses the semantic projection and reads **ratio 1.0000 — expected 19,579,
actual 19,579.** It predicts the register count to the register, so it can now catch real
pruning.

⚑ **AND THAT IS USEFUL NEWS, not just a correction: an abstaining pair costs ~8 FF, not
2,688.** Spare injection tops are nearly free until something actually reads them.

## STILL OPEN

* ⛔ **M13 is untouched and sits in the path**: shipped `cell6_inj.sv` census
  `{30:648, 180:36}` vs generator `cell6_fwd_inj.sv` `{30:540, 90:36, 180:36}`.
  **Regenerating the cell would put a different permutation on the chip than the verified one.**
* No place-and-route, no bitstream, no device run for any branch RTL.
* `weld_cert.sv` is kept in the tree as the **record of a wrong form**, not for use.
