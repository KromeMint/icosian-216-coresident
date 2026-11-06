set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
set_param general.maxThreads 1
foreach K {64 256} {
  puts "\n===== fold_bank SHIFT-LOAD K=$K W=32 ====="
  create_project -in_memory -part $P
  read_verilog -sv $wd/fold_cell2.sv
  synth_design -top fold_bank -mode out_of_context -part $P -generic W=32 -generic K=$K
  set u [report_utilization -return_string]
  foreach l [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|CLB Registers|CARRY8|DSPs|F7 Muxes)} $l]} { puts "  K$K $l" } }
  close_project
}
puts "BANK2-DONE"
