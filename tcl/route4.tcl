set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
set_param general.maxThreads 1
puts "===== ROUTE mode AB  (both organizations coresident) ====="
create_project -in_memory -part $P
foreach f [list $wd/cell6_4.sv $wd/ring36_4.sv $wd/ring216_4.sv] { read_verilog -sv $f }
synth_design -top ring216_4 -mode out_of_context -part $P -flatten_hierarchy none \
  -generic EN3=1 -generic EN4=1
create_clock -name clk -period 5.000 [get_ports clk]
opt_design; place_design; phys_opt_design; route_design
write_checkpoint -force $wd/ab_route.dcp
set u [report_utilization -return_string]
set fh [open $wd/util_AB_route.rpt w]; puts $fh $u; close $fh
foreach l [split $u "\n"] {
  if {[regexp {^\| (CLB LUTs|CLB Registers|CARRY8|DSPs|F7 Muxes|F8 Muxes)} $l]} { puts "ROUTE $l" } }
set w [get_property SLACK [get_timing_paths -delay_type max]]
puts "ROUTE_WNS $w   FMAX [format %.1f [expr {1000.0/(5.0-$w)}]] MHz"
puts "ROUTE_UNROUTED [llength [get_nets -hier -filter {ROUTE_STATUS==UNROUTED}]]"
report_timing_summary -file $wd/timing_AB.rpt
report_power -file $wd/power_AB.rpt
puts "AB-ROUTE-DONE"
