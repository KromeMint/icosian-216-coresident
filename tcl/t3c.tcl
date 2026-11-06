set sd $::env(HOME)/icosian-lattice-computer
set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
proc arm {name mode wd sd P} {
  puts "\n======== $name  RDMODE=$mode ========"
  create_project -in_memory -part $P
  read_verilog -sv $sd/rtl/golden_mul_cp.sv
  read_verilog -sv $wd/fib_carrier_lane.sv
  synth_design -top fib_carrier_lane -mode out_of_context -part $P \
     -generic W=32 -generic RDMODE=$mode
  create_clock -name clk -period 5.000 [get_ports clk]
  set u [report_utilization -return_string]
  set fh [open $wd/util_$name.rpt w]; puts $fh $u; close $fh
  foreach line [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|LUT as Logic|CLB Registers|CARRY8|DSPs|F7 Muxes|F8 Muxes|Block RAM Tile)} $line]} { puts "  $line" }
  }
  set wns [get_property SLACK [get_timing_paths -delay_type max]]
  puts "  SYNTH_WNS=$wns"
  close_project
}
arm lane_tap 0 $wd $sd $P
puts "TAP-DONE"
