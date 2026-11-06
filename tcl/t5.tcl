set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
create_project -in_memory -part $P
read_verilog -sv $wd/dipole_cert.sv
read_verilog -sv $wd/dipole_field.sv
synth_design -top dipole_field -mode out_of_context -part $P -generic W=32
create_clock -name vclk -period 5.000 -waveform {0 2.5}
set u [report_utilization -return_string]
set fh [open $wd/util_dipole.rpt w]; puts $fh $u; close $fh
foreach line [split $u "\n"] {
  if {[regexp {^\| (CLB LUTs|LUT as Logic|CLB Registers|CARRY8|DSPs|F7 Muxes|F8 Muxes|Block RAM Tile)} $line]} { puts "SYNTH $line" }
}
puts "DIPOLE-DONE"
