set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
set_param general.maxThreads 1
foreach {nm a b} {BOTH 1 1  SIX666 1 0  SIX36 0 1} {
  puts "\n===== native216 $nm  EN_666=$a EN_636=$b ====="
  create_project -in_memory -part $P
  read_verilog -sv $wd/native216.sv
  if {[catch {synth_design -top native216 -mode out_of_context -part $P \
        -generic EN_666=$a -generic EN_636=$b -flatten_hierarchy none} e]} {
    puts "  SYNTH_FAIL"; close_project; continue }
  set u [report_utilization -return_string]
  set fh [open $wd/util_n216_$nm.rpt w]; puts $fh $u; close $fh
  foreach l [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|CLB Registers|CARRY8|DSPs|F7 Muxes|F8 Muxes|Block RAM Tile)} $l]} { puts "  $nm $l" } }
  puts "  $nm FF_PREDICTED 181440"
  close_project
}
puts "N216-DONE"
