# hw_console.tcl -- drive the INJECTABLE A+B 216 on a live KV260 over VIO.
#
#   HWMODE=probes             discover and print the VIO probe map. DO THIS FIRST.
#   HWMODE=dump    OUT=path   sweep coordinates with the engine halted, write a dump
#   HWMODE=run     RUNN=n     run exactly n ticks (no injection), then dump
#   HWMODE=inject  RUNN=n     inject on tick 1, run n ticks total, then dump
#
# env: BIT, OUT, HWMODE, RUNN, IJBLK, IJPLATE, IJSLOT, IJVAL,
#      SLOTS (default 120), PLATES (default 216), HWURL (default localhost:3121)
#
# ⛔⛔⛔ THE SEQUENCER IS IN FABRIC AND THIS SCRIPT ONLY POKES LEVELS. Jip caught 061520Z that
#   an earlier version of this file did NOT enforce the single-tick injection the oracle
#   assumes. A VIO commit takes MILLISECONDS -- ~5,000,000 cycles at 100 MHz -- so nothing
#   here can last one cycle. The old code raised enable and inj_en together and held them
#   across an `after 50`: the target node was re-forced every cycle, so the label never left
#   as a POINT perturbation and inj_val smeared along the whole orbit segment, while
#   check_silicon.py predicted exactly ONE overridden node. The mismatch would have read as
#   a hardware fault.
#   ⇒ `ring216_inj` edge-detects run_go, runs EXACTLY run_n ticks, and fires the override on
#     tick 1 ONLY. This is September's proven shape (`perm_cpu_top.sv`): the host holds a
#     level, the FABRIC decides when to stop, and the tick count is READ BACK.
#   ⇒ **ALWAYS READ ticks_done AND BELIEVE IT OVER THE COMMAND.** A sequencer whose count
#     cannot be checked is an assumption, not an instrument.
#
# ⛔ PS-PL isolation and the PL clock come FIRST, in this order, or none of this works:
#     xsdb silicon/scripts/bringup.tcl     (isolation: a JTAG-loaded fabric gets NO clock)
#     PLMHZ=100 xsdb tcl/setpl.tcl         (TCK must sit BELOW the fabric clock, or the
#                                           debug hub -- i.e. the VIO -- does not work)
# ⚠ Dummy probes at index 0 in BOTH directions: the Xilinx VIO index-0 width bug is real.
set bit  [expr {[info exists ::env(BIT)]    ? $::env(BIT)    : ""}]
set mode [expr {[info exists ::env(HWMODE)] ? $::env(HWMODE) : "probes"}]
set out  [expr {[info exists ::env(OUT)]    ? $::env(OUT)    : "/dev/shm/hwdump.txt"}]
set url  [expr {[info exists ::env(HWURL)]  ? $::env(HWURL)  : "localhost:3121"}]
set nsl  [expr {[info exists ::env(SLOTS)]  ? $::env(SLOTS)  : 120}]
set npl  [expr {[info exists ::env(PLATES)] ? $::env(PLATES) : 216}]
set runn [expr {[info exists ::env(RUNN)]   ? $::env(RUNN)   : 1}]
set ib   [expr {[info exists ::env(IJBLK)]   ? $::env(IJBLK)   : 0}]
set ip   [expr {[info exists ::env(IJPLATE)] ? $::env(IJPLATE) : 0}]
set is   [expr {[info exists ::env(IJSLOT)]  ? $::env(IJSLOT)  : 2}]
set iv   [expr {[info exists ::env(IJVAL)]   ? $::env(IJVAL)   : 99}]

open_hw_manager
connect_hw_server -url $url
open_hw_target
set dev [lindex [get_hw_devices] 0]
current_hw_device $dev
puts "DEVICE [get_property PART $dev]"
if {$bit ne ""} {
  set_property PROGRAM.FILE $bit $dev
  puts "PROGRAMMING $bit"
  program_hw_devices $dev
  puts "PROGRAM-OK"
}
refresh_hw_device -quiet $dev
set vios [get_hw_vios]
if {[llength $vios] == 0} {
  error "NO VIO -- bitstream not loaded, or no debug hub. Check: isolation removed, PL clock\
 set ABOVE JTAG TCK, and that this bitstream contains vio_0."
}
set vio [lindex $vios 0]
puts "VIO $vio"

# ---- probe discovery: never guess Vivado's generated names
array set PO {}; array set PI {}
foreach p [get_hw_probes -of_objects $vio] {
  set nm [get_property NAME.HIER $p]
  puts "PROBE dir=[get_property DIRECTION $p] width=[get_property WIDTH $p] name=$nm"
  if {[regexp {probe_out(\d+)} $nm -> i]} { set PO($i) $p } \
  elseif {[regexp {probe_in(\d+)} $nm -> i]} { set PI($i) $p }
}
puts "PROBE_OUT_COUNT [array size PO]   PROBE_IN_COUNT [array size PI]"
if {$mode eq "probes"} { puts "=== PROBES-DONE ==="; close_hw_manager; return }

foreach i {1 2 3 4 5 6 7 8 9 10 11} {
  if {![info exists PO($i)]} {
    error "missing probe_out$i -- this bitstream has [array size PO] probe_outs. The\
 INJECTABLE build has 12. Are you pointed at top_216ab.bit, the NO-INJECTION control?"
  }
}
foreach i {1 2 3} { if {![info exists PI($i)]} { error "missing probe_in$i (rd_q/ticks_done/busy)" } }
set P_GO $PO(1); set P_N $PO(2); set P_ARM $PO(3)
set P_IB $PO(4); set P_IP $PO(5); set P_IS $PO(6); set P_IV $PO(7)
set P_SB $PO(8); set P_SC $PO(9); set P_RP $PO(10); set P_RS $PO(11)
set P_Q  $PI(1); set P_TD $PI(2); set P_BUSY $PI(3)

proc wr {p v w} { set_property OUTPUT_VALUE [format %0*b $w $v] $p ; commit_hw_vio $p }
proc rd {p} { refresh_hw_vio -update_output_values 1 [get_hw_vios] ; return [get_property INPUT_VALUE $p] }
proc b2i {s} { return [expr 0b$s] }

# ---- the sequenced run. run_go is a LEVEL; the fabric counts and stops.
proc do_run {n arm} {
  global P_GO P_N P_ARM P_TD P_BUSY
  wr $P_GO 0 1
  wr $P_N $n 16
  wr $P_ARM $arm 1
  wr $P_GO 1 1            ;# rising edge -> fabric loads n and runs exactly n ticks
  after 200               ;# far longer than n ticks at 100 MHz; the fabric self-halts
  wr $P_GO 0 1
  wr $P_ARM 0 1
  set td [b2i [rd $P_TD]]
  set bz [b2i [rd $P_BUSY]]
  puts "TICKS_COMMANDED $n   TICKS_DONE $td   BUSY $bz"
  if {$bz != 0} { error "ENGINE STILL BUSY after the run -- raise the settle time" }
  if {$td != $n} {
    error "TICK COUNT MISMATCH: commanded $n, fabric did $td. Believe $td. Do NOT compare a\
 dump against the commanded count -- pass --ticks $td to check_silicon.py."
  }
  return $td
}

set did 0
if {$mode eq "inject"} {
  puts "INJECT blk=$ib plate=$ip slot=$is val=$iv  then run_n=$runn (override on tick 1 ONLY)"
  wr $P_IB $ib 3 ; wr $P_IP $ip 3 ; wr $P_IS $is 7 ; wr $P_IV $iv 7
  set did [do_run $runn 1]
} elseif {$mode eq "run"} {
  puts "RUN run_n=$runn, no injection"
  set did [do_run $runn 0]
} else {
  puts "DUMP: engine halted, state held"
}

set fh [open $out w]
puts $fh "# hw_console.tcl HWMODE=$mode part=[get_property PART $dev] plates=$npl slots=$nsl"
if {$mode eq "inject"} { puts $fh "# INJECT blk=$ib plate=$ip slot=$is val=$iv TICKS_DONE=$did" }
if {$mode eq "run"}    { puts $fh "# RUN TICKS_DONE=$did" }
puts $fh "# blk cell plate slot rd_q_binary rd_q_dec"
set n 0
for {set gp 0} {$gp < $npl} {incr gp} {
  set blk [expr {$gp/36}] ; set cell [expr {($gp/6)%6}] ; set plt [expr {$gp%6}]
  wr $P_SB $blk 3 ; wr $P_SC $cell 3 ; wr $P_RP $plt 3
  for {set s 0} {$s < $nsl} {incr s} {
    wr $P_RS $s 7
    set b [rd $P_Q]
    puts $fh "$blk $cell $plt $s $b [b2i $b]"
    incr n
  }
  if {$gp % 12 == 0} { puts "PROGRESS plate $gp/$npl ($n reads)" ; flush $fh }
}
close $fh
puts "WROTE $out ($n reads)  TICKS_DONE=$did"
puts "=== HW-DONE ==="
close_hw_manager
