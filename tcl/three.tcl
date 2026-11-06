set pd $::env(HOME)/icosian-lattice-computer/plate1
set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
set_param general.maxThreads 1
foreach {nm top} {cell36 cell36_top  cell216 cell216_top  flat36x6 flat36x6_top} {
  puts "\n===== $nm ====="
  create_project -in_memory -part $P
  read_verilog -sv $pd/${nm}_top.sv
  if {[catch {synth_design -top $top -mode out_of_context -part $P -flatten_hierarchy none} e]} {
    puts "  $nm SYNTH_FAIL"; close_project; continue }
  set u [report_utilization -return_string]
  set fh [open $wd/util_three_$nm.rpt w]; puts $fh $u; close $fh
  foreach l [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|CLB Registers|CARRY8|DSPs|F7 Muxes|F8 Muxes|Block RAM Tile)} $l]} { puts "  $nm $l" } }
  close_project
}
puts "THREE-DONE"
