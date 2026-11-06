# setpl.tcl -- set and VERIFY the KV260 PL clock, for xsdb.
#
#   PLMHZ=100 xsdb tcl/setpl.tcl
#
# ⛔⛔ WHY THIS EXISTS, and it is the thing that would have cost the night:
#   `silicon/RESULTS.md` bring-up notes, in his own words:
#     "keep JTAG TCK below the fabric clock for the debug hub"
#   `bringup.tcl` sets PL0 to 0x01043200 = IOPLL 1000.0 / 50 / 4 = **5.000 MHz** (measured
#   061354Z). Vivado's default JTAG TCK is 15 MHz. **TCK ABOVE THE FABRIC CLOCK BREAKS THE
#   DEBUG HUB — which is exactly how the VIO is driven.** A 5 MHz fabric with 15 MHz TCK is
#   a VIO that reads garbage or not at all, and nothing about it looks like a clock problem.
#
#   The A+B build closes with WNS +3.016 against the 100 MHz (10 ns) constraint, so raising
#   the PL clock to 100 MHz is both safe and 6.7x above default TCK. That is the fix.
#   The other fix -- lowering TCK -- is slower and makes a 25,920-node sweep crawl.
#
# ⛔ And the first wall, also his note: "PS-PL isolation is the wall. A stock boot that loads
#   no PL leaves the PS-PL isolation up, so a JTAG-loaded fabric gets NO CLOCK -- 'clock
#   enabled in a register' != 'clock in the fabric'." Run `bringup.tcl` FIRST.
#
# PL0_REF_CTRL @ 0xFF5E00C0 : bit24 CLKACT · [21:16] DIVISOR1 · [13:8] DIVISOR0 · [2:0] SRCSEL
# field layout confirmed against silicon/scripts/rdclk.tcl, not just arithmetic.
# ⇒⇒ CLOCK SOURCE AND DIVISOR, ARCHITECTURALLY NOT LINEARLY. CO 061955Z: "make sure you are
#   approaching the timing given the architecture we have in the framework and not based on
#   linear convention." A linear MHz ladder off ONE pll hides the structure:
#     IOPLL  999.999 MHz : /14 = 71.429   /10 = 100     /8  = 125
#     RPLL  1066.666 MHz : /15 = 71.111   /5  = 213.333  <- a 3:1 HARMONIC PAIR
#   My "71 MHz PASS" was IOPLL/14 = 71.429, which is NOT 1/3 of anything I then tested.
#   RPLL/5 and RPLL/15 are exactly 3:1, and d0=5 equals the tick pipeline latency (5 stages).
#   PL0_REF_CTRL SRCSEL: 0 = IOPLL, 2 = RPLL, 3 = DPLL.
#   Usage:  PLSRC=RPLL PLDIV=5  xsdb tcl/setpl.tcl      (explicit source + divisor)
#           PLMHZ=71            xsdb tcl/setpl.tcl      (legacy IOPLL table)
set want [expr {[info exists ::env(PLMHZ)] ? $::env(PLMHZ) : 100}]
# PL = IOPLL(1000) / DIVISOR0 / DIVISOR1. Extended 061920Z for the fmax sweep.
array set DIVS { 250 {4 1}  200 {5 1}  166 {6 1}  142 {7 1}  125 {8 1}  111 {9 1} \
                  100 {10 1}  90 {11 1}  83 {12 1}  76 {13 1}  71 {14 1}  66 {15 1} \
                   62 {16 1}  58 {17 1}  55 {18 1}  52 {19 1}  50 {20 1}  40 {25 1} \
                   33 {30 1}  25 {40 1}  20 {50 1}  10 {100 1}  5 {50 4} }
array set SRCSEL { IOPLL 0  RPLL 2  DPLL 3 }
array set SRCADDR { IOPLL 0xFF5E0020  RPLL 0xFF5E0030  DPLL 0xFF5E0030 }
if {[info exists ::env(PLSRC)] && [info exists ::env(PLDIV)]} {
    set src $::env(PLSRC)
    if {![info exists SRCSEL($src)]} { error "PLSRC must be IOPLL|RPLL|DPLL, got $src" }
    set d0 $::env(PLDIV); set d1 1
    set sel $SRCSEL($src)
    set val [expr {(1<<24) | ($d1<<16) | ($d0<<8) | $sel}]
    set want "" ; set explicit 1
} else {
    if {![info exists DIVS($want)]} { error "PLMHZ must be one of [lsort -integer [array names DIVS]], got $want" }
    lassign $DIVS($want) d0 d1
    set src IOPLL ; set sel 0 ; set explicit 0
    set val [expr {(1<<24) | ($d1<<16) | ($d0<<8)}]
}

connect
targets -set -filter {name =~ "*PSU*"}
set io [mrd -force -value $SRCADDR($src)]
set fb [expr {($io>>8) & 0x7F}]
set dv [expr {($io>>16) & 1}]
set pll [expr {33.333 * $fb / ($dv ? 2 : 1)}]
puts [format "%s_CTRL 0x%08X  FBDIV %d DIV2 %d  -> %s %.3f MHz" $src $io $fb $dv $src $pll]

set before [mrd -force -value 0xFF5E00C0]
puts [format "PL0 BEFORE 0x%08X -> %.3f MHz" $before \
  [expr {$pll / (($before>>8)&0x3F) / (($before>>16)&0x3F)}]]

mwr -force 0xFF5E00C0 $val
after 100
set after [mrd -force -value 0xFF5E00C0]
set got [expr {$pll / (($after>>8)&0x3F) / (($after>>16)&0x3F)}]
puts [format "PL0 AFTER  0x%08X -> %.3f MHz   (wanted %s)" $after $got $want]
# ⇒ THE REGISTER READBACK IS THE WITNESS. The MHz figure is DERIVED from PS_REF_CLK, which is
#   33.3333... and written here as 33.333 -- so 100 MHz computes as 99.999. Asserting the
#   derived value to 0.001 failed on a clock that was set perfectly (061515Z). Assert the
#   bytes; treat the frequency as an interpretation of them, with a tolerance that reflects
#   the rounded constant it came from.
if {$after != $val} { error [format "WRITE DID NOT TAKE: wrote 0x%08X, read 0x%08X" $val $after] }
if {!$explicit && [expr {abs($got - $want)}] > 0.05} { error "CLOCK MISMATCH: got $got MHz, wanted $want MHz" }
if {$got <= 15.0} {
  puts "⚠ FABRIC $got MHz IS AT OR BELOW THE 15 MHz DEFAULT JTAG TCK."
  puts "  The debug hub needs TCK < fabric clock. Either raise PLMHZ or lower TCK with"
  puts "  'set_property PARAM.FREQUENCY <hz> \[current_hw_target\]' before open_hw_target."
} else {
  puts "OK: fabric $got MHz is above default TCK 15 MHz -- debug hub margin [format %.1f [expr {$got/15.0}]]x"
}
puts "SETPL-DONE"
disconnect
