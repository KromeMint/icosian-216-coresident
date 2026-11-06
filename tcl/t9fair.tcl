set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
proc go {name top files W wd P} {
  puts "\n===== $name  W=$W ====="
  create_project -in_memory -part $P
  foreach f $files { read_verilog -sv $f }
  synth_design -top $top -mode out_of_context -part $P -generic W=$W
  create_clock -name clk -period 10.000 [get_ports clk]
  opt_design; place_design; phys_opt_design; route_design
  set u [report_utilization -return_string]
  foreach l [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|CLB Registers|CARRY8|DSPs|F7 Muxes)} $l]} { puts "  UTIL $l" } }
  set w [get_property SLACK [get_timing_paths -delay_type max]]
  puts "  WNS $w  FMAX [format %.1f [expr {1000.0/(10.0-$w)}]] MHz"
  report_power -file $wd/power_${name}.rpt
  foreach k {{Total On-Chip Power} {Dynamic } {Device Static}} {
    catch {puts "  PWR [exec grep -m1 $k $wd/power_${name}.rpt]"} }
  puts "  UNROUTED [llength [get_nets -hier -filter {ROUTE_STATUS==UNROUTED}]]"
  close_project
}
go norm_clk   norm_clocked   [list $wd/norm_cert.sv $wd/obs_clocked.sv]                     3  $wd $P
go dipole_clk dipole_clocked [list $wd/dipole_cert.sv $wd/dipole_field.sv $wd/obs_clocked.sv] 32 $wd $P
puts "FAIR-DONE"
