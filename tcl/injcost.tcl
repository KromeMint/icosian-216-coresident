set here [file normalize [file dirname [info script]]]
set part xck26-sfvc784-2LV-c
set_param general.maxThreads 1
foreach {nm top file} {A_baseline cell6_4 cell6_4.sv B_varindex cell6_inj_var cell6_inj_var.sv C_onehot cell6_inj_oh cell6_inj_oh.sv} {
  puts "======== ARM $nm top=$top ========"
  read_verilog -sv [file join $here $file]
  synth_design -top $top -part $part -mode out_of_context -flatten_hierarchy none
  set u [report_utilization -return_string]
  foreach line [split $u "\n"] {
    if {[regexp {CLB LUTs|CLB Registers|F7 Muxes|F8 Muxes|CARRY8|DSPs|LUT as Memory} $line]} { puts "  $line" }
  }
  puts "ARMDONE $nm"
  close_project -delete
}
puts "=== INJCOST COMPLETE ==="
