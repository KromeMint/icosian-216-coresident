set wd $::env(HOME)/fib-synth-measurements/t3
set sd $::env(HOME)/icosian-lattice-computer
set P xck26-sfvc784-2LV-c
# Route + POWER for the two native observers. Small designs; write DCPs so power can be re-run.
proc go {name top files W per wd P} {
  puts "\n===== $name  W=$W ====="
  create_project -in_memory -part $P
  foreach f $files { read_verilog -sv $f }
  if {[catch {synth_design -top $top -mode out_of_context -part $P -generic W=$W} e]} {
    puts "  SYNTH_FAIL $e"; close_project; return }
  if {[llength [get_ports -quiet clk]]} { create_clock -name clk -period $per [get_ports clk] } \
  else { create_clock -name vclk -period $per }
  opt_design; place_design; phys_opt_design; route_design
  write_checkpoint -force $wd/${name}_route.dcp
  set u [report_utilization -return_string]
  foreach l [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|CLB Registers|CARRY8|DSPs|F7 Muxes)} $l]} { puts "  UTIL $l" }
  }
  set w [get_property SLACK [get_timing_paths -delay_type max]]
  puts "  WNS $w"
  if {$w ne "" && $w > -1000} { puts "  FMAX [format %.1f [expr {1000.0/($per-$w)}]] MHz" }
  report_power -file $wd/power_${name}.rpt
  set pw [lindex [split [exec grep -m1 {Total On-Chip Power} $wd/power_${name}.rpt] |] 2]
  puts "  POWER_W $pw   (vectorless estimate, NOT a board measurement)"
  puts "  UNROUTED [llength [get_nets -hier -filter {ROUTE_STATUS==UNROUTED}]]"
  close_project
}
go norm3    norm_cert    [list $wd/norm_cert.sv]                        3  5.0 $wd $P
go dipole   dipole_field [list $wd/dipole_cert.sv $wd/dipole_field.sv]  32 5.0 $wd $P
puts "T9-DONE"
