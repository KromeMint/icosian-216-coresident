# hw_console.tcl -- drive the A+B 216 engine on a live KV260 over VIO.
#
#   HWMODE=probes            discover and print the VIO probe map. DO THIS FIRST.
#   HWMODE=dump   OUT=path   sweep coordinates with enable=0, write a dump
#   HWMODE=tick   OUT=path   let it run, halt, then dump  (T is UNCONTROLLED -- see below)
#
# env: BIT (bitstream), OUT, HWMODE, SLOTS (default all 120), PLATES (default all 216),
#      HWURL (default localhost:3121)
#
# ⛔ WHY TICK COUNT IS UNCONTROLLED, AND WHY THE TEST IS STILL EXACT:
#    ring216_4 has `enable` but NO tick counter and no step-N one-shot. A VIO commit takes
#    milliseconds; at the measured 5.000 MHz PL clock that is thousands of cycles. So we
#    cannot apply exactly 30 ticks.
#    ⇒ But C^30 = I, so after ANY T the state is C^(T mod 30): it MUST equal one of exactly
#      30 configurations. Matching none falsifies the tick; matching exactly one identifies
#      the phase and confirms it. The uncontrolled T costs us the phase, not the verdict.
#
# ⚠ rd_q is PIPELINED (cell6_4 registers pw[], ring216_4 registers q2). Reads need the clock
#   running, which it is -- CLKACT=1, 5.000 MHz measured. VIO latency swamps the pipeline.
# ⚠ Dummy probes sit at index 0 in BOTH directions (Xilinx VIO index-0 width bug). Real
#   signals are probe_out1..5 and probe_in1.
set bit  [expr {[info exists ::env(BIT)]    ? $::env(BIT)    : ""}]
set mode [expr {[info exists ::env(HWMODE)] ? $::env(HWMODE) : "probes"}]
set out  [expr {[info exists ::env(OUT)]    ? $::env(OUT)    : "/dev/shm/hwdump.txt"}]
set url  [expr {[info exists ::env(HWURL)]  ? $::env(HWURL)  : "localhost:3121"}]
set nsl  [expr {[info exists ::env(SLOTS)]  ? $::env(SLOTS)  : 120}]
set npl  [expr {[info exists ::env(PLATES)] ? $::env(PLATES) : 216}]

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
if {[llength $vios] == 0} { error "NO VIO FOUND -- is the bitstream loaded and does it contain vio_0?" }
set vio [lindex $vios 0]
puts "VIO $vio"

# ---- probe discovery: never guess Vivado's generated probe names
array set PO {}; array set PI {}
foreach p [get_hw_probes -of_objects $vio] {
  set nm   [get_property NAME.HIER $p]
  set dir  [get_property DIRECTION $p]
  set wid  [get_property WIDTH $p]
  puts "PROBE dir=$dir width=$wid name=$nm  full=$p"
  if {[regexp {probe_out(\d+)} $nm -> i]} { set PO($i) $p } \
  elseif {[regexp {probe_in(\d+)} $nm -> i]} { set PI($i) $p }
}
if {$mode eq "probes"} { puts "=== PROBES-DONE ==="; close_hw_manager; return }

foreach i {1 2 3 4 5} { if {![info exists PO($i)]} { error "missing probe_out$i" } }
if {![info exists PI(1)]} { error "missing probe_in1 (rd_q)" }
set P_EN $PO(1); set P_BLK $PO(2); set P_CELL $PO(3); set P_PLT $PO(4); set P_SLOT $PO(5)
set P_Q  $PI(1)

proc wr {p v w} { set_property OUTPUT_VALUE [format %0*b $w $v] $p ; commit_hw_vio $p }
proc rdq {q} { refresh_hw_vio -update_output_values 1 [get_hw_vios] ; return [get_property INPUT_VALUE $q] }

if {$mode eq "tick"} {
  puts "TICK: enable=1, running (T UNCONTROLLED), then halting"
  wr $P_EN 1 1
  after 250
  wr $P_EN 0 1
  puts "TICK: halted"
} else {
  wr $P_EN 0 1
  puts "DUMP: enable=0, state held"
}

set fh [open $out w]
puts $fh "# hw_console.tcl HWMODE=$mode  part=[get_property PART $dev]  plates=$npl slots=$nsl"
puts $fh "# blk cell plate slot rd_q_binary rd_q_dec"
set n 0
for {set gp 0} {$gp < $npl} {incr gp} {
  set blk [expr {$gp/36}] ; set cell [expr {($gp/6)%6}] ; set plt [expr {$gp%6}]
  wr $P_BLK $blk 3 ; wr $P_CELL $cell 3 ; wr $P_PLT $plt 3
  for {set s 0} {$s < $nsl} {incr s} {
    wr $P_SLOT $s 7
    set b [rdq $P_Q]
    puts $fh "$blk $cell $plt $s $b [expr 0b$b]"
    incr n
  }
  if {$gp % 12 == 0} { puts "PROGRESS plate $gp/$npl  ($n reads)" ; flush $fh }
}
close $fh
puts "WROTE $out  ($n reads)"
puts "=== HW-DONE ==="
close_hw_manager
