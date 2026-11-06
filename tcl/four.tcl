set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
set_param general.maxThreads 1
foreach {nm e3 e4} {A 1 0  B 0 1  AB 1 1} {
  puts "\n===== mode $nm  EN3=$e3 EN4=$e4 ====="
  create_project -in_memory -part $P
  foreach f [list $wd/cell6_4.sv $wd/ring36_4.sv $wd/ring216_4.sv] { read_verilog -sv $f }
  if {[catch {synth_design -top ring216_4 -mode out_of_context -part $P \
       -flatten_hierarchy none -generic EN3=$e3 -generic EN4=$e4} e]} {
    puts "  $nm SYNTH_FAIL"; close_project; continue }
  create_clock -name clk -period 5.000 [get_ports clk]
  set u [report_utilization -return_string]
  set fh [open $wd/util_4_$nm.rpt w]; puts $fh $u; close $fh
  foreach l [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|CLB Registers|CARRY8|DSPs|F7 Muxes|F8 Muxes)} $l]} { puts "  $nm $l" } }
  puts "  $nm WNS [get_property SLACK [get_timing_paths -delay_type max]]  FFGATE [expr {[llength [get_cells -hier -filter {PRIMITIVE_GROUP==FLOP_LATCH}]]/181440.0}]"
  close_project
}
puts "FOUR-DONE"
