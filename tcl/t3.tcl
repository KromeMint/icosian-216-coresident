set sd $::env(HOME)/icosian-lattice-computer
set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
proc arm {name top files P wd} {
  puts "\n======== $name  top=$top  W=32 ========"
  create_project -in_memory -part $P
  foreach f $files { read_verilog -sv $f }
  synth_design -top $top -mode out_of_context -part $P -flatten_hierarchy none -generic W=32
  create_clock -name clk -period 5.000 [get_ports clk]
  set u [report_utilization -return_string]
  set fh [open $wd/util_$name.rpt w]; puts $fh $u; close $fh
  foreach line [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|LUT as Logic|CLB Registers|CARRY8|DSPs|Block RAM Tile)} $line]} { puts "  $line" }
  }
  close_project
}
arm fib_fwd fib_step_fwd [list $sd/rtl/golden_mul_cp.sv $wd/wrappers.sv] $P $wd
arm fib_inv fib_step_inv [list $sd/rtl/golden_mul_cp.sv $wd/wrappers.sv] $P $wd
arm gen_mul gen_mul_ctl  [list $sd/rtl/golden_mul.sv $sd/rtl/golden_mul_cp.sv $wd/wrappers.sv] $P $wd
puts "T3-DONE"
