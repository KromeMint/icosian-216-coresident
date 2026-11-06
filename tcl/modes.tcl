set pd $::env(HOME)/icosian-lattice-computer/plate1
set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
set_param general.maxThreads 1
set jobs [list \
  B_live  ring216_sp3_top [list $pd/ring216_sp3_top.sv     $pd/ring36_sp3.sv $pd/cell6_sp3.sv] \
  B_dec   ring216_sp3_dec [list $pd/sim/ring216_sp3_dec.sv $pd/ring36_sp3.sv $pd/cell6_sp3.sv] ]
foreach {nm top files} $jobs {
  puts "\n===== $nm ====="
  create_project -in_memory -part $P
  foreach f $files { read_verilog -sv $f }
  if {[catch {synth_design -top $top -mode out_of_context -part $P -flatten_hierarchy none} e]} {
    puts "  $nm SYNTH_FAIL $e"; close_project; continue }
  create_clock -name clk -period 5.000 [get_ports clk]
  set u [report_utilization -return_string]
  set fh [open $wd/util_mode_$nm.rpt w]; puts $fh $u; close $fh
  foreach l [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|CLB Registers|CARRY8|DSPs|F7 Muxes|F8 Muxes)} $l]} { puts "  $nm $l" } }
  puts "  $nm SYNTH_WNS [get_property SLACK [get_timing_paths -delay_type max]]"
  close_project
}
puts "MODES-DONE"
