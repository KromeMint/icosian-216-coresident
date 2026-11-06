set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
foreach W {32 8 4 3} {
  puts "\n===== norm_cert W=$W ====="
  create_project -in_memory -part $P
  read_verilog -sv $wd/norm_cert.sv
  synth_design -top norm_cert -mode out_of_context -part $P -generic W=$W
  set u [report_utilization -return_string]
  set fh [open $wd/util_norm_W$W.rpt w]; puts $fh $u; close $fh
  foreach l [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|CARRY8|DSPs)} $l]} { puts "  $l" }
  }
  close_project
}
puts "T6B-DONE"
