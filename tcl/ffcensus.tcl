# FF/DSP census that CANNOT silently read zero. Vivado 2026.1: the FF group is REGISTER,
# NOT FLOP_LATCH -- an unknown property VALUE makes get_cells return {} with no error, and
# every FFGATE 0.0 this watch came from that. DSP must match REF_NAME==DSP48E2; matching
# PRIMITIVE_GROUP sub-cells over-counted 192 as 1,728.
proc census {need} {
  set ff  [llength [get_cells -hier -filter {PRIMITIVE_GROUP==REGISTER}]]
  set seq [llength [get_cells -hier -filter {IS_SEQUENTIAL}]]
  set dsp [llength [get_cells -hier -filter {REF_NAME==DSP48E2}]]
  set lut [llength [get_cells -hier -filter {PRIMITIVE_GROUP==LUT}]]
  if {$ff == 0 && $seq != 0} { error "CENSUS BROKEN: REGISTER=0 but IS_SEQUENTIAL=$seq" }
  if {$ff != $seq} { puts "  WARN REGISTER=$ff != IS_SEQUENTIAL=$seq -- latches present?" }
  puts [format "  LUT %7d   FF %7d   DSP48E2 %5d   FF_GATE %.4f" $lut $ff $dsp [expr {$ff*1.0/$need}]]
  return $ff
}
