set wd $::env(HOME)/fib-synth-measurements/t3
set sd $::env(HOME)/icosian-lattice-computer
set P xck26-sfvc784-2LV-c
proc arm {name top files P wd} {
  puts "\n===== $name ====="
  create_project -in_memory -part $P
  foreach f $files { read_verilog -sv $f }
  synth_design -top $top -mode out_of_context -part $P -generic W=32
  set u [report_utilization -return_string]
  set fh [open $wd/util_$name.rpt w]; puts $fh $u; close $fh
  foreach l [split $u "\n"] {
    if {[regexp {^\| (CLB LUTs|CLB Registers|CARRY8|DSPs|F7 Muxes|F8 Muxes)} $l]} { puts "  $l" }
  }
  close_project
}
arm norm_self   norm_cert     [list $wd/norm_cert.sv] $P $wd
arm mag_rom     magnitude_cpu [list $sd/rtl/golden_mul.sv $sd/silicon/coresident/interferometer/magnitude_cpu.sv] $P $wd
puts "T6-DONE"
