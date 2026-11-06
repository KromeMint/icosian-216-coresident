set wd $::env(HOME)/fib-synth-measurements/t3
set rtl $::env(HOME)/fib-icosian-architecture/prototypes
set P xck26-sfvc784-2LV-c
create_project -in_memory -part $P
read_verilog -sv $rtl/seed_decoder_serial/rtl/iam_seed_decoder120_serial.sv
synth_design -top iam_seed_decoder120_serial -mode out_of_context -part $P -generic W=32
create_clock -name clk -period 10.000 [get_ports clk]
opt_design; place_design; phys_opt_design; route_design
write_checkpoint -force $wd/serial_route.dcp
set u [report_utilization -return_string]
foreach l [split $u "\n"] {
  if {[regexp {^\| (CLB LUTs|CLB Registers|CARRY8|DSPs|F7 Muxes|Block RAM Tile)} $l]} { puts "UTIL $l" }
}
set w [get_property SLACK [get_timing_paths -delay_type max]]
puts "WNS $w   FMAX [format %.1f [expr {1000.0/(10.0-$w)}]] MHz"
report_power -file $wd/power_serial.rpt
puts "UNROUTED [llength [get_nets -hier -filter {ROUTE_STATUS==UNROUTED}]]"
puts "SERIAL-DONE"
