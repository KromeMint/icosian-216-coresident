set sd $::env(HOME)/icosian-lattice-computer
set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
set_param general.maxThreads 1
foreach W {16 8 4} {
  puts "\n===== golden_cell6 W=$W ====="
  create_project -in_memory -part $P
  read_verilog -sv [list $sd/sim144/golden_cell6.sv $sd/rtl/golden_seam_node.sv $sd/rtl/golden_seam.sv]
  synth_design -top golden_cell6 -part $P -mode out_of_context -generic W=$W
  set u [report_utilization -return_string]
  foreach l [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|CLB Registers|CARRY8|DSPs|F7 Muxes)} $l]} { puts "  SYN $l" } }
  set need [expr {6*120*7 + 6*12*9*$W}]
  puts "  FF_PREDICTED $need"
  close_project
}
puts "SWEEP-DONE"
