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
# ⛔ PROBES.FILE IS NOT OPTIONAL. Without the .ltx the VIO is DETECTED but reports
#   **PROBE COUNT 0** -- it exists with no probe names, and every probe lookup fails with no
#   error that mentions a missing file. Measured 070235Z on top_216ab: `get_hw_vios` returned
#   hw_vio_1 and `get_hw_probes` returned an empty list. The .ltx was sitting in the impl_1
#   directory the whole time. `progcap.tcl` worked on the sieves precisely because it set this.
set ltx [expr {[info exists ::env(LTX)] ? $::env(LTX) : ""}]
if {$ltx eq "" && $bit ne ""} {
  set guess [file rootname $bit].ltx
  if {[file exists $guess]} { set ltx $guess ; puts "LTX auto-found: $ltx" }
}
if {$bit ne ""} {
  set_property PROGRAM.FILE $bit $dev
  if {$ltx ne ""} { set_property PROBES.FILE $ltx $dev ; set_property FULL_PROBES.FILE $ltx $dev }
  puts "PROGRAMMING $bit"
  program_hw_devices $dev
  puts "PROGRAM-OK"
} elseif {$ltx ne ""} {
  set_property PROBES.FILE $ltx $dev ; set_property FULL_PROBES.FILE $ltx $dev
}
refresh_hw_device $dev
if {$ltx eq ""} { puts "⚠ NO LTX -- probe names will be EMPTY and every probe lookup will fail." }
set vios [get_hw_vios]
if {[llength $vios] == 0} {
  error "NO VIO -- bitstream not loaded, or no debug hub. Check: isolation removed, PL clock\
 set ABOVE JTAG TCK, and that this bitstream contains vio_0."
}
set vio [lindex $vios 0]
puts "VIO $vio"

# ---- probe discovery: BY SIGNAL NAME, not by probe index.
# ⛔ MEASURED 070240Z: Vivado names VIO probes after the CONNECTED NETS in the wrapper, not
#   `probe_out0..N`. On top_216ab the probe list is: <const0>, rd_q, dmy_o, en_vio, sel_blk,
#   sel_cell, rd_plate, rd_slot. An index-based regex finds NOTHING and reports
#   PROBE_OUT_COUNT 0 while the VIO is plainly present. Match the names from the wrapper --
#   they are mine, they are in top_216*.sv, and they are self-documenting.
# ⛔ GUARD NAME.HIER: the pseudo-probe `<const0>` has no NAME.HIER and an unguarded
#   get_property aborts the script (Labtoolstcl 44-152). Seen on the ILA too.
array set PR {}
foreach p [get_hw_probes -of_objects $vio] {
  set nm ""
  foreach prop {NAME.HIER NAME} { if {$nm eq "" && ![catch {set v [get_property $prop $p]}]} { set nm $v } }
  if {$nm eq ""} { set nm "$p" }
  set wd "?" ; catch {set wd [get_property WIDTH $p]}
  puts "PROBE $nm  width=$wd"
  set PR([file tail $nm]) $p
}
puts "PROBE_COUNT [array size PR]"
proc pr {n} {
  upvar #0 PR arr
  if {![info exists arr($n)]} { error "probe '$n' not found. Present: [lsort [array names arr]]" }
  return $arr($n)
}
# ---- WHICH ARM? both are legitimate and they have different maps.
#   top_216inj (deliverable): run_go run_n inj_arm inj_blk inj_plate inj_slot inj_val
#                             sel_blk sel_cell rd_plate rd_slot | rd_q ticks_done busy
#   top_216ab  (CONTROL)    : en_vio sel_blk sel_cell rd_plate rd_slot | rd_q
#                             NO sequencer, NO injection -- en_vio is a bare level.
if {[info exists PR(run_go)]} {
  set ARM inj
  set P_GO [pr run_go]; set P_N [pr run_n]; set P_ARM_P [pr inj_arm]
  set P_IB [pr inj_blk]; set P_IP [pr inj_plate]; set P_IS [pr inj_slot]; set P_IV [pr inj_val]
  set P_SB [pr sel_blk]; set P_SC [pr sel_cell]; set P_RP [pr rd_plate]; set P_RS [pr rd_slot]
  set P_Q  [pr rd_q];    set P_TD [pr ticks_done]; set P_BUSY [pr busy]
} elseif {[info exists PR(en_vio)]} {
  set ARM ab
  set P_EN [pr en_vio]
  set P_SB [pr sel_blk]; set P_SC [pr sel_cell]; set P_RP [pr rd_plate]; set P_RS [pr rd_slot]
  set P_Q  [pr rd_q]
  puts "ARM=ab -- the NO-INJECTION CONTROL. HWMODE=inject/run UNAVAILABLE (no fabric"
  puts "  sequencer, no injection port). HWMODE=dump works and IS the seed+addressing test (T3)."
} else {
  error "cannot identify the arm. Probes present: [lsort [array names PR]].\
 Expected run_go (injectable) or en_vio (control). A VIO with no .ltx reports zero probes."
}
puts "ARM $ARM"
if {$mode eq "probes"} { puts "=== PROBES-DONE ==="; close_hw_manager; return }
if {$ARM eq "ab" && ($mode eq "inject" || $mode eq "run")} {
  error "HWMODE=$mode needs the injectable build. This is top_216ab, the control arm."
}

# ⛔ SET THE RADIX, THEN WRITE DECIMAL. VIO probes default to HEX, and writing a binary
#   string fails with:
#     [Designutils 20-1474] The hw_probe VIO value [000] has [3] value characters.
#     The required number of value characters for radix [HEX], is [1].
#   Measured 070240Z. September's sieve_recur_prog_sweep.tcl sets INPUT_VALUE_RADIX for the
#   same reason -- follow that convention: force UNSIGNED on every probe, then pass plain
#   integers both directions and never format a bit string by hand.
foreach pv [list $P_SB $P_SC $P_RP $P_RS] { set_property OUTPUT_VALUE_RADIX UNSIGNED $pv }
if {$ARM eq "ab"}  { set_property OUTPUT_VALUE_RADIX UNSIGNED $P_EN }
if {$ARM eq "inj"} {
  foreach pv [list $P_GO $P_N $P_ARM_P $P_IB $P_IP $P_IS $P_IV] { set_property OUTPUT_VALUE_RADIX UNSIGNED $pv }
  set_property INPUT_VALUE_RADIX UNSIGNED $P_TD
  set_property INPUT_VALUE_RADIX UNSIGNED $P_BUSY
}
set_property INPUT_VALUE_RADIX UNSIGNED $P_Q

proc wr {p v} { set_property OUTPUT_VALUE $v $p ; commit_hw_vio $p }
proc rd {p} { refresh_hw_vio [get_hw_vios] ; return [get_property INPUT_VALUE $p] }

# ---- the sequenced run. run_go is a LEVEL; the fabric counts and stops.
proc do_run {n arm} {
  global P_GO P_N P_ARM_P P_TD P_BUSY
  wr $P_GO 0
  wr $P_N $n
  wr $P_ARM_P $arm
  wr $P_GO 1            ;# rising edge -> fabric loads n and runs exactly n ticks
  after 200               ;# far longer than n ticks at 100 MHz; the fabric self-halts
  wr $P_GO 0
  wr $P_ARM_P 0
  set td [rd $P_TD]
  set bz [rd $P_BUSY]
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
  wr $P_IB $ib ; wr $P_IP $ip ; wr $P_IS $is ; wr $P_IV $iv
  set did [do_run $runn 1]
} elseif {$mode eq "run"} {
  puts "RUN run_n=$runn, no injection"
  set did [do_run $runn 0]
} elseif {$ARM eq "ab"} {
  wr $P_EN 0
  puts "DUMP (control arm): enable=0, state held at its FF-INIT seed"
} else {
  puts "DUMP: engine halted, state held"
}

set fh [open $out w]
puts $fh "# hw_console.tcl HWMODE=$mode part=[get_property PART $dev] plates=$npl slots=$nsl"
if {$mode eq "inject"} { puts $fh "# INJECT blk=$ib plate=$ip slot=$is val=$iv TICKS_DONE=$did" }
if {$mode eq "run"}    { puts $fh "# RUN TICKS_DONE=$did" }
puts $fh "# blk cell plate slot rd_q_dec"
# STRIDE: read every STRIDE'th slot. Default 1 = the full 25,920. A stride >1 is for the
# fmax bracket only -- it covers all 216 plates (so all 36 blocks) at reduced slot density.
# ⛔ A strided dump is NOT a 25,920/25,920 result and must never be reported as one.
set strd [expr {[info exists ::env(STRIDE)] ? $::env(STRIDE) : 1}]
if {$strd != 1} { puts "DUMP: STRIDE=$strd -- SUBSAMPLE, [expr {$npl*(($nsl+$strd-1)/$strd)}] of [expr {$npl*$nsl}] nodes" }
set n 0
set t0 [clock milliseconds]
for {set gp 0} {$gp < $npl} {incr gp} {
  set blk [expr {$gp/36}] ; set cell [expr {($gp/6)%6}] ; set plt [expr {$gp%6}]
  wr $P_SB $blk ; wr $P_SC $cell ; wr $P_RP $plt
  for {set s 0} {$s < $nsl} {incr s $strd} {
    wr $P_RS $s
    set v [rd $P_Q]
    puts $fh "$blk $cell $plt $s $v"
    incr n
  }
  if {$gp % 12 == 0} { puts "PROGRESS plate $gp/$npl ($n reads)" ; flush $fh }
}
set el [expr {([clock milliseconds]-$t0)/1000.0}]
close $fh
# ⚑ MEASURED host drain rate. This is wall clock over JTAG, not a fabric figure.
puts [format "DRAIN: %d reads in %.3f s = %.1f node-reads/s (JTAG/VIO host path, MEASURED)" $n $el [expr {$n/$el}]]
puts "WROTE $out ($n reads)  TICKS_DONE=$did"
puts "=== HW-DONE ==="
close_hw_manager
