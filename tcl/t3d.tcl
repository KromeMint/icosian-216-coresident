set sd $::env(HOME)/icosian-lattice-computer
set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
create_project -in_memory -part $P
read_verilog -sv $sd/rtl/golden_mul_cp.sv
read_verilog -sv $wd/fib_lane_shift.sv
synth_design -top fib_lane_shift -mode out_of_context -part $P -generic W=32
create_clock -name clk -period 5.000 [get_ports clk]
set u [report_utilization -return_string]
set fh [open $wd/util_shift_synth.rpt w]; puts $fh $u; close $fh
foreach line [split $u "\n"] {
  if {[regexp {^\| (CLB LUTs|LUT as Logic|LUT as Memory|CLB Registers|CARRY8|DSPs|F7 Muxes|F8 Muxes|Block RAM Tile)} $line]} { puts "SYNTH $line" }
}
puts "SYNTH_WNS=[get_property SLACK [get_timing_paths -delay_type max]]"
opt_design; place_design; phys_opt_design; route_design
set u2 [report_utilization -return_string]
set fh2 [open $wd/util_shift_route.rpt w]; puts $fh2 $u2; close $fh2
foreach line [split $u2 "\n"] {
  if {[regexp {^\| (CLB LUTs|LUT as Logic|LUT as Memory|CLB Registers|CARRY8|DSPs|F7 Muxes|F8 Muxes|Block RAM Tile)} $line]} { puts "ROUTE $line" }
}
set w [get_property SLACK [get_timing_paths -delay_type max]]
puts "ROUTE_WNS=$w  FMAX=[format %.1f [expr {1000.0/(5.0-$w)}]]"
report_timing_summary -file $wd/timing_shift.rpt
puts "SHIFT-DONE"
