# ring216_inj (A+B CORESIDENT) -> KV260 BITSTREAM.
#
# Adapted from plate1/build216tap8.tcl, which copied sim144/build216.tcl, which copied
# silicon/scripts/build_coresident.tcl. PS-only BD for clock/reset, VIO for the console,
# NO ILA. Same lineage, different engine and a different readout.
#
# ⇒⇒ WHAT IS DIFFERENT FROM tap8, AND IT IS THE POINT:
#    tap8 emits ONE 32-BIT VERDICT from 8 fixed taps. This builds the ADDRESSED readout --
#    the staged 120:1 that costs 183,253 FF and 21,168 F7 / 10,584 F8 muxes -- because the
#    A+B machine's claim is CORESIDENCY: one state, many views. A fixed tap cannot
#    demonstrate that. The console selects (blk, cell, plate, slot) and reads the 7-bit
#    label at that coordinate, which is how you show A and B are both live on ONE state.
#
# ⚠ ring216_inj HAS NO RESET PORT. clk + enable only; it self-seeds from FF INIT (the
#   reset-independent power-up one-shot carried from sieve72_core.sv). Do not invent a rst.
#
# ⚠ VIO INDEX-0 DUMMY PROBES, BOTH DIRECTIONS. The Xilinx VIO index-0 width bug synthesized
#   a 4-bit probe_out0 as 1-bit. Every real signal sits at index >= 1. Carried from
#   manip_top.sv and manip216_top.sv; this is a real bug, not superstition.
#
# ⚠ PLFREQ DEFAULTS TO 100 MHz. Post-route fmax on this design is 309.2 MHz (WNS +1.766 at
#   5.000 ns OOC), so the board clock is NOT the binding constraint. Override with PLFREQ.
#
# EN3/EN4 select the organization, and all three modes are worth building:
#   EN3=1 EN4=1  -> A+B coresident  (the headline: 50,538 LUT / 183,253 FF / 309.2 MHz)
#   EN3=1 EN4=0  -> A alone, 36 groups of 6
#   EN3=0 EN4=1  -> B alone, 6 groups of 36
# Override with ABMODE=ab|a|b. Project name carries the mode so builds do not collide.
set here [file normalize [file dirname [info script]]]
# ⛔ LOCATION-INDEPENDENT. The old line was `$here/../../icosian-lattice-computer/...`, which is
#   true ONLY when this script sits at ~/<onedir>/<tcl>. The repo copy lives one level deeper
#   (~/Desktop/icosian-216-machine/tcl) so `../..` resolved to ~/Desktop and the repo's own build
#   script COULD NOT RUN AT ALL -- measured 070505Z. Try candidates; error naming all of them.
set _cands [list \
  [file join $here .. .. icosian-lattice-computer silicon scripts common.tcl] \
  [file join $here .. .. .. icosian-lattice-computer silicon scripts common.tcl] \
  [file join $env(HOME) icosian-lattice-computer silicon scripts common.tcl]]
set _common ""
foreach _c $_cands { if {[file exists $_c]} { set _common [file normalize $_c]; break } }
if {$_common eq ""} { error "common.tcl not found. Tried:\n  [join $_cands "\n  "]" }
puts "PROG: common.tcl = $_common"
source $_common
set part xck26-sfvc784-2LV-c
set mode   [expr {[info exists ::env(ABMODE)] ? $::env(ABMODE) : "ab"}]
set plfreq [expr {[info exists ::env(PLFREQ)] ? $::env(PLFREQ) : 100}]
switch -- $mode {
  ab { set en3 1 ; set en4 1 }
  a  { set en3 1 ; set en4 0 }
  b  { set en3 0 ; set en4 1 }
  default { error "ABMODE must be ab|a|b, got '$mode'" }
}
# ⛔ CELLSRC selects the cell file. cell6_inj.sv = what is on silicon now ({30:648,180:36}).
#   cell6_fwd_inj.sv = the INTENDED permutation ({30:540,90:36,180:36}, the 36 ninety-cycles
#   restored). Both declare `module cell6_inj`, so exactly one may be in the project.
# ⛔ TAG goes in the PROJECT NAME: `file delete -force $proj` below would otherwise DESTROY the
#   existing build's project directory.
set cellsrc [expr {[info exists ::env(CELLSRC)] ? $::env(CELLSRC) : "cell6_inj.sv"}]
set tag     [expr {[info exists ::env(TAG)]     ? $::env(TAG)     : ""}]
# ⛔ In the flat working dir (~/fib-synth-measurements/t3) every .sv sits beside this script.
#   In the REPO they are split: the cell/ring trio is in rtl/, top_216inj.sv is in tcl/.
#   Resolve each independently and ERROR naming the path, never fall back silently.
set rtldir [expr {[info exists ::env(RTLDIR)] ? $::env(RTLDIR) : \
                  [expr {[file exists [file join $here .. rtl ring216_inj.sv]] \
                         ? [file normalize [file join $here .. rtl]] : $here}]}]
set topdir [expr {[file exists [file join $here top_216inj.sv]] ? $here \
                                                                : $rtldir}]
if {![file exists $rtldir/$cellsrc]} { error "MISSING CELLSRC $rtldir/$cellsrc" }
set proj [file join $vivado_root ico216inj_${mode}${tag}_proj]
puts "PROG: mode=$mode  EN3=$en3 EN4=$en4  PLFREQ=$plfreq  part=$part"
puts "PROG: CELLSRC=$cellsrc  TAG='$tag'"
puts "PROG: rtldir=$rtldir"
puts "PROG: topdir=$topdir"

file delete -force $proj
create_project ico216inj_$mode $proj -part $part
set_property board_part xilinx.com:kv260_som:part0:2.0 [current_project]
add_files -norecurse [list $rtldir/$cellsrc $rtldir/ring36_inj.sv $rtldir/ring216_inj.sv]

# ---- VIO: 6 probe_out (dummy, enable, blk, cell, plate, slot), 2 probe_in (dummy, rd_q)
puts "PROG: VIO -- out: dummy1 run_go1 run_n16 inj_arm1 injblk3 injplate3 injslot7 injval7"
puts "PROG:             selblk3 selcell3 rdplate3 rdslot7   (12 probe_out)"
puts "PROG:        in : dummy1 rd_q7 ticks_done16 busy1      (4 probe_in).   NO ILA."
puts "PROG:  Dummy probes at index 0 BOTH directions -- Xilinx index-0 width bug is real."
create_ip -name vio -vendor xilinx.com -library ip -version 3.0 -module_name vio_0
set_property -dict [list \
  CONFIG.C_NUM_PROBE_OUT {12} CONFIG.C_NUM_PROBE_IN {4} \
  CONFIG.C_PROBE_OUT0_WIDTH {1}  CONFIG.C_PROBE_OUT1_WIDTH {1} \
  CONFIG.C_PROBE_OUT2_WIDTH {16} CONFIG.C_PROBE_OUT3_WIDTH {1} \
  CONFIG.C_PROBE_OUT4_WIDTH {3}  CONFIG.C_PROBE_OUT5_WIDTH {3} \
  CONFIG.C_PROBE_OUT6_WIDTH {7}  CONFIG.C_PROBE_OUT7_WIDTH {7} \
  CONFIG.C_PROBE_OUT8_WIDTH {3}  CONFIG.C_PROBE_OUT9_WIDTH {3} \
  CONFIG.C_PROBE_OUT10_WIDTH {3} CONFIG.C_PROBE_OUT11_WIDTH {7} \
  CONFIG.C_PROBE_IN0_WIDTH {1}   CONFIG.C_PROBE_IN1_WIDTH {7} \
  CONFIG.C_PROBE_IN2_WIDTH {16}  CONFIG.C_PROBE_IN3_WIDTH {1} \
  CONFIG.C_PROBE_OUT2_INIT_VAL {0x0001} ] [get_ips vio_0]
set_property generate_synth_checkpoint false [get_files vio_0.xci]
generate_target all [get_files vio_0.xci]

puts "PROG: PS-only BD (clock/reset source), PL0 at $plfreq MHz"
create_bd_design bd
set ps [create_bd_cell -type ip -vlnv [get_ipdefs -all *zynq_ultra_ps_e:3.5 -quiet] ps]
set_property -dict [list CONFIG.PSU__FPGA_PL0_ENABLE {1} \
  CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ $plfreq CONFIG.PSU__USE__FABRIC__RST {1} \
  CONFIG.PSU__USE__M_AXI_GP0 {0} CONFIG.PSU__USE__M_AXI_GP2 {0}] $ps
create_bd_port -dir O -type clk pl_clk0
connect_bd_net [get_bd_pins ps/pl_clk0] [get_bd_ports pl_clk0]
create_bd_port -dir O -type rst pl_resetn0
connect_bd_net [get_bd_pins ps/pl_resetn0] [get_bd_ports pl_resetn0]
assign_bd_address -quiet
validate_bd_design
save_bd_design
make_wrapper -files [get_files bd.bd] -top
add_files -norecurse [file join $proj ico216inj_${mode}.gen sources_1 bd bd hdl bd_wrapper.v]

puts "PROG: top wrapper -- read from disk, NOT generated through Tcl puts."
# ⛔ 061455Z: generating this through `puts $fh` put LITERAL BACKSLASHES in the output --
#   `wire \\[2:0] sel_blk` is an ESCAPED IDENTIFIER named "[2:0]", silently making every
#   3- and 7-bit control a 1-BIT WIRE. Two layers of escaping (python -> Tcl -> file).
#   The wrapper now lives on disk as a real file. One layer, no escaping, greppable.
if {![file exists $topdir/top_216inj.sv]} { error "MISSING $topdir/top_216inj.sv" }
add_files -norecurse $topdir/top_216inj.sv
set_property top top_216inj [current_fileset]

puts "PROG: synth + impl + bitstream (maxThreads 1 -- protects the CO's desktop)"
set_param general.maxThreads 1
launch_runs synth_1 -jobs 1
wait_on_run synth_1
if {[get_property PROGRESS [get_runs synth_1]] != "100%"} { error "SYNTH FAILED mode=$mode" }
launch_runs impl_1 -to_step write_bitstream -jobs 1
wait_on_run impl_1
if {[get_property PROGRESS [get_runs impl_1]] != "100%"} { error "IMPL FAILED mode=$mode" }
set rd [get_property DIRECTORY [get_runs impl_1]]
open_run impl_1
puts "GATE_FF_COUNT    [llength [get_cells -hier -filter {PRIMITIVE_GROUP==REGISTER}]]"
puts "GATE_FF_REQUIRED 181440"
puts "GATE_SRL_COUNT   [llength [get_cells -hier -filter {PRIMITIVE_SUBGROUP==SRL}]]"
puts "GATE_DSP_COUNT   [llength [get_cells -hier -filter {PRIMITIVE_GROUP==DSP}]]"
# ⛔ GATE ON TIMING, DO NOT JUST PRINT IT. Vivado writes a bitstream even when timing
#   FAILS -- write_bitstream is not gated on slack. An earlier version of this script only
#   PRINTED WNS, so a timing-violating bitstream would have reached the board looking clean
#   (all four resource gates would still pass). 061920Z.
set wns [get_property SLACK [get_timing_paths -delay_type max]]
set whs [get_property SLACK [get_timing_paths -delay_type min]]
puts "WNS $wns"
puts "WHS $whs"
if {$wns < 0} { error "TIMING FAILED: WNS = $wns ns. DO NOT PROGRAM THIS BITSTREAM." }
if {$whs < 0} { error "HOLD FAILED: WHS = $whs ns. DO NOT PROGRAM THIS BITSTREAM." }
puts "TIMING_GATE PASS  (WNS $wns, WHS $whs)"
report_utilization   -file $rd/top_216inj_${mode}${tag}_util.rpt
report_timing_summary -file $rd/top_216inj_${mode}${tag}_timing.rpt
puts "BIT $rd/top_216inj.bit"
puts "=== BUILD216AB DONE mode=$mode ==="
