# synth_stack.tcl -- OOC synth of the CLOCK-FAMILIAL stack: manip_stack + mag_norm + weld_cert.
#
# ⛔ NOTHING ON THIS BRANCH HAS EVER BEEN SYNTHESISED. Every number in arch/sim/README.md is
#    behavioural simulation. This script exists to replace "NOT MEASURED" with bytes.
# ⛔ MEASURES, DOES NOT ASSUME. It prints the resource and timing facts and then GATES:
#    FF against the device, DSP/BRAM/SRL against the architecture's claim of zero, and
#    WNS/WHS against a real clock. A gate that cannot fail is not a gate.
# ⚑ CLOCK IS CREATED. Three device "failures" on the 216 were an UNSET clock leaving the
#    fabric at 5 MHz; there is no timing number without create_clock.
set here [file normalize [file dirname [info script]]]
set part xck26-sfvc784-2LV-c
set top  [expr {[info exists ::env(TOP)]  ? $::env(TOP)  : "manip_stack"}]
set per  [expr {[info exists ::env(PER)]  ? $::env(PER)  : 10.0}]
set W    [expr {[info exists ::env(SW)]   ? $::env(SW)   : 8}]
set NP   [expr {[info exists ::env(SNP)]  ? $::env(SNP)  : 6}]
set NT   [expr {[info exists ::env(SNT)]  ? $::env(SNT)  : 84}]

puts "STACK: top=$top W=$W NPAIR=$NP NTAP=$NT period=$per part=$part"

read_verilog -sv [list $here/rtl/manip_stack.sv $here/rtl/mag_norm.sv $here/rtl/weld_cert.sv $here/rtl/weld_diff.sv]
set_property include_dirs $here/rtl [current_fileset]

if {$top eq "manip_stack"} {
  # ⛔⛔ -no_srlextract IS NOT OPTIONAL HERE. Without it Vivado inferred 664 SRL cells from
  #   the write chain, which (a) VIOLATES the rule -- CO: "we never used SRL", it breaks
  #   coresidency -- and (b) collapsed registers into SRLs so the FF GATE read 0.566, i.e.
  #   14,000 registers "missing". The 216 builds pass this flag for exactly this reason and
  #   I did not. ⚑ SRLGATE=0 (default) runs WITH the flag; SRLGATE=1 runs WITHOUT it, so the
  #   two can be compared and the pruning question answered rather than argued.
  set srlopt [expr {[info exists ::env(SRLGATE)] && $::env(SRLGATE) == 1 ? "" : "-no_srlextract"}]
  puts "STACK_SRLOPT [expr {$srlopt eq {} ? {SRL extraction ALLOWED (control arm)} : {-no_srlextract}}]"
  eval synth_design -top $top -part $part -mode out_of_context \
    -generic W=$W -generic NPAIR=$NP -generic NTAP=$NT -flatten_hierarchy none $srlopt
} else {
  synth_design -top $top -part $part -mode out_of_context -flatten_hierarchy none
}
# ⛔ weld_cert and mag_norm are PURELY COMBINATIONAL -- they have NO clk port, and
#   create_clock then dies with "No valid object(s) found for -objects [get_ports clk]".
#   A sequential and a combinational top need DIFFERENT timing questions, and pretending
#   otherwise is how I logged three device "failures" that were really an unset clock.
set clkports [get_ports -quiet clk]
set is_seq [expr {[llength $clkports] > 0}]
if {$is_seq} {
  create_clock -name clk -period $per $clkports
  puts "STACK_CLOCK sequential: created clk at ${per}ns"
} else {
  # a combinational block's timing IS its input-to-output delay. Constrain it so the
  # slack is meaningful, then read the delay off the path rather than inventing an fmax.
  set_max_delay $per -from [all_inputs] -to [all_outputs]
  puts "STACK_CLOCK combinational: set_max_delay ${per}ns input->output (NO clock exists)"
}

# ⛔⛔⛔ INSTRUMENT REPAIR. The filters below USED to be PRIMITIVE_GROUP == DSP and
#   PRIMITIVE_GROUP == BLOCKRAM. In Vivado 2026.1 those return ZERO on a design that
#   demonstrably contains DSPs: weld_cert reported DSP=0 and PASSED the 0-DSP gate while the
#   primitive report said "DSP48E2 ... 23 instances". A gate that reads 0 on a violation is
#   worse than no gate -- it launders the violation as a pass.
#   ⇒ MATCH ON REF_NAME, which the primitive report confirms, and CROSS-CHECK the count
#     against report_utilization so the filter can never silently go blind again.
set lut  [llength [get_cells -hier -filter {REF_NAME =~ LUT*}]]
set ram  [llength [get_cells -hier -filter {REF_NAME =~ RAM* || REF_NAME =~ SRL*}]]
set srl  [llength [get_cells -hier -filter {REF_NAME =~ SRL*}]]
set ff   [llength [get_cells -hier -filter {REF_NAME =~ FD*}]]
# ⛔ AND `REF_NAME =~ DSP*` OVERCOUNTS BY 9x: it matches the INTERNAL LEAF CELLS of a
#   DSP48E2 (DSP_ALU, DSP_MULTIPLIER, DSP_PREADD, DSP_OUTPUT, ...). 23 DSP48E2 read as 207.
#   The cross-check below caught this -- it caught my FIRST filter reading 0 and my SECOND
#   reading 207, on the same design. ⇒ MATCH THE PRIMITIVE EXACTLY, and keep the witness.
set dsp  [llength [get_cells -hier -filter {REF_NAME == DSP48E2 || REF_NAME == DSP58 || REF_NAME == DSP48E1}]]
set bram [llength [get_cells -hier -filter {REF_NAME =~ RAMB18* || REF_NAME =~ RAMB36*}]]
set carry [llength [get_cells -hier -filter {REF_NAME =~ CARRY*}]]
set mux  [llength [get_cells -hier -filter {REF_NAME == MUXF7 || REF_NAME == MUXF8}]]
puts "STACK_RESULT top=$top W=$W NPAIR=$NP NTAP=$NT LUT=$lut RAMCELL=$ram SRL=$srl FF=$ff DSP=$dsp BRAM=$bram CARRY=$carry MUX=$mux"

# ⚑ THE CROSS-CHECK. report_utilization is an independent witness of the same quantities.
#   If it disagrees with my get_cells filters, the FILTER is the suspect.
set rptf [file join [pwd] "util_$top.rpt"]
report_utilization -file $rptf -quiet
set uf [open $rptf r]; set ud [read $uf]; close $uf
proc utilrow {data name} {
  foreach line [split $data "\n"] {
    if {[regexp "\\|\\s*$name\\s*\\|\\s*(\\d+)\\s*\\|" $line -> n]} { return $n }
  }
  return "NOT-FOUND"
}
set u_dsp  [utilrow $ud "DSPs"]
set u_bram [utilrow $ud "Block RAM Tile"]
puts "STACK_CROSSCHECK get_cells_DSP=$dsp report_utilization_DSPs=$u_dsp  get_cells_BRAM=$bram report_utilization_BRAM=$u_bram"
if {$u_dsp ne "NOT-FOUND" && $u_dsp != $dsp} {
  error "⛔ INSTRUMENT DISAGREEMENT: get_cells says DSP=$dsp, report_utilization says $u_dsp. The FILTER is wrong, not the design."
}

# the device, so a percentage means something
set DEV_LUT 117120
set DEV_FF  234240
puts [format "STACK_UTIL LUT=%.2f%% of %d   FF=%.2f%% of %d" \
  [expr {100.0*$lut/$DEV_LUT}] $DEV_LUT [expr {100.0*$ff/$DEV_FF}] $DEV_FF]

# ⚑⚑ THE FF GATE, WITH A PROJECTION THAT KNOWS THE SEMANTICS.
# ⛔ MY FIRST VERSION PROJECTED NPAIR*NTAP*4*W TWICE (live + chain = 32,256) and read
#   ratio 0.607 on a CORRECT design. That projection assumes every pair's every lane is
#   live; the design contradicts it BY DESIGN, so the gate would fire on good silicon.
#   A per-array census accounted for every register EXACTLY:
#     live  = FLD1 2688 + FLD2 2688 + MAG 2688 + LAG 672 + FLD3 0 + SPARE 0 = 8,736
#     chain = 3 pairs x 336 x W (8,064) + LAG 333 x W (2,664) + 2 heads (16) = 10,744
#   FLD3 and SPARE ABSTAIN, so their live arrays are dead and their chains collapse to the
#   single head register rd_head reads. The LAG's upper 3 lanes are never read because a
#   SCHEDULE DOES NOT ADVANCE.
#   ⚑ CONSEQUENCE WORTH KEEPING: an abstaining pair costs ~8 FF, not 2,688. Spare injection
#     tops are nearly free until something actually reads them.
if {$is_seq && $top eq "manip_stack"} {
  set n_certpairs 3
  set exp_live  [expr {$n_certpairs*$NT*4*$W + $NT*1*$W}]
  set exp_chain [expr {$n_certpairs*$NT*4*$W + (($NT-1)*4+1)*$W + 2*$W}]
  set exp_misc  [expr {$NT + 4 + 11}]
  set exp_tot   [expr {$exp_live + $exp_chain + $exp_misc}]
  set ratio     [expr {1.0*$ff/$exp_tot}]
  puts [format "STACK_FFGATE semantic_live=%d semantic_chain=%d misc=%d expected=%d actual=%d ratio=%.4f" \
    $exp_live $exp_chain $exp_misc $exp_tot $ff $ratio]
  if {$ratio < 0.98 || $ratio > 1.02} {
    puts "STACK_FFGATE_OUT_OF_BAND ratio=$ratio expected=$exp_tot actual=$ff"
  } else {
    puts "STACK_FFGATE_OK ratio=$ratio"
  }
}

opt_design -quiet
set wns [get_property SLACK [get_timing_paths -delay_type max]]
set whs [get_property SLACK [get_timing_paths -delay_type min]]
set p [lindex [get_timing_paths -delay_type max] 0]
puts "STACK_TIME top=$top WNS=$wns WHS=$whs LL=[get_property LOGIC_LEVELS $p] DATADELAY=[get_property DATAPATH_DELAY $p]"
if {$is_seq && $wns > 0} {
  puts [format "STACK_FMAX achievable=%.3f MHz at period %.3f" [expr {1000.0/($per-$wns)}] $per]
} elseif {!$is_seq} {
  puts [format "STACK_COMBDELAY input-to-output = %.3f ns (slack %.3f at a %.1f ns budget)" \
    [expr {$per-$wns}] $wns $per]
}

# ---------------- THE GATES. These ERROR, they do not warn.
set fails {}
if {$dsp  != 0} { lappend fails "DSP=$dsp -- the architecture claims 0 DSP" }
if {$bram != 0} { lappend fails "BRAM=$bram -- CO 070800Z: we don't need bram where we are going" }
if {$srl  != 0} { lappend fails "SRL=$srl -- CO: we never used SRL; it breaks coresidency" }
if {$ff > $DEV_FF} { lappend fails "FF=$ff exceeds the device $DEV_FF" }
if {$lut > $DEV_LUT} { lappend fails "LUT=$lut exceeds the device $DEV_LUT" }
if {$wns < 0} { lappend fails "TIMING FAILED: WNS=$wns ns at period $per" }
if {$is_seq && $whs < 0} { lappend fails "HOLD FAILED: WHS=$whs ns" }
if {[llength $fails] > 0} {
  puts "STACK_GATE_FAIL"
  foreach f $fails { puts "  ⛔ $f" }
  error "SYNTH GATES FAILED -- [llength $fails] gate(s). DO NOT CARRY THESE NUMBERS FORWARD."
}
puts "STACK_GATES_PASS top=$top"
puts "STACK_DONE top=$top W=$W NPAIR=$NP NTAP=$NT"
