set sd $::env(HOME)/icosian-lattice-computer
set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
set_param general.maxThreads 1
create_project -in_memory -part $P
read_verilog -sv [list $sd/sim144/golden_cell6.sv $sd/rtl/golden_seam_node.sv $sd/rtl/golden_seam.sv]
synth_design -top golden_cell6 -part $P -mode out_of_context -generic W=16 -flatten_hierarchy none
report_utilization -hierarchical -file $wd/gc_hier.rpt
# count the primitives by the cell path that owns them
foreach {nm pat} {CARRY8 CARRY8 F7 MUXF7 F8 MUXF8 LUT LUT*} {
  set cells [get_cells -hier -filter "REF_NAME =~ $pat"]
  puts "TOTAL $nm = [llength $cells]"
}
# where do the CARRY8s live?
array set own {}
foreach c [get_cells -hier -filter {REF_NAME==CARRY8}] {
  set p [get_property PARENT $c]
  incr own($p)
}
puts "\nCARRY8 BY PARENT:"
foreach k [lsort [array names own]] { puts "  $own($k)  $k" }
array set ow2 {}
foreach c [get_cells -hier -filter {REF_NAME=~MUXF7}] {
  set p [get_property PARENT $c]; incr ow2($p)
}
puts "\nMUXF7 BY PARENT:"
foreach k [lsort [array names ow2]] { puts "  $ow2($k)  $k" }
puts "HIER-DONE"
