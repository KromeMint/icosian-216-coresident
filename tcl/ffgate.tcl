set wd $::env(HOME)/fib-synth-measurements/t3
set P xck26-sfvc784-2LV-c
set_param general.maxThreads 1
open_checkpoint $wd/ab_route.dcp
puts "WHY DOES MY FF CENSUS READ 0? -- testing filters against report_utilization's 183,253"
foreach {nm flt} {
  FLOP_LATCH {PRIMITIVE_GROUP==REGISTER}
  REGISTER   {PRIMITIVE_GROUP==REGISTER}
  FLOP       {PRIMITIVE_SUBGROUP==FLOP}
  FDRE       {REF_NAME==FDRE}
  FD_any     {REF_NAME=~FD*}
  IS_SEQ     {IS_SEQUENTIAL}
} {
  puts [format "  %-12s %8d" $nm [llength [get_cells -hier -filter $flt]]]
}
puts "  distinct REF_NAMEs among sequential cells:"
set seen {}
foreach c [get_cells -hier -filter {IS_SEQUENTIAL}] {
  set r [get_property REF_NAME $c]
  if {[lsearch $seen $r] < 0} { lappend seen $r }
}
puts "    $seen"
puts "FFGATE-DONE"
