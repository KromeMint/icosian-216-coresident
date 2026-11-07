# synth_fatnode.tcl -- OOC synth sweep of fatnode_plate across W.
# ⛔ MEASURES, does not assume: LUT6 count, whether LUTRAM inferred, FF, and timing.
set here [file normalize [file dirname [info script]]]
set part xck26-sfvc784-2LV-c
set W $::env(FW)
set per [expr {[info exists ::env(PER)] ? $::env(PER) : 10.0}]
puts "FAT: W=$W period=$per part=$part"
read_verilog -sv $here/rtl/fatnode_plate.sv
synth_design -top fatnode_plate -part $part -mode out_of_context \
  -generic W=$W -flatten_hierarchy none
create_clock -name clk -period $per [get_ports clk]
set lut  [llength [get_cells -hier -filter {REF_NAME =~ LUT*}]]
set ram  [llength [get_cells -hier -filter {PRIMITIVE_SUBGROUP == LUTRAM || REF_NAME =~ RAM*}]]
set srl  [llength [get_cells -hier -filter {PRIMITIVE_SUBGROUP == SRL}]]
set ff   [llength [get_cells -hier -filter {REF_NAME =~ FD*}]]
set dsp  [llength [get_cells -hier -filter {PRIMITIVE_GROUP == DSP}]]
set bram [llength [get_cells -hier -filter {PRIMITIVE_GROUP == BLOCKRAM}]]
set mux  [llength [get_cells -hier -filter {REF_NAME == MUXF7 || REF_NAME == MUXF8}]]
puts "FAT_RESULT W=$W LUT=$lut RAMCELL=$ram SRL=$srl FF=$ff DSP=$dsp BRAM=$bram MUX=$mux"
opt_design -quiet
set wns [get_property SLACK [get_timing_paths -delay_type max]]
set whs [get_property SLACK [get_timing_paths -delay_type min]]
set p [lindex [get_timing_paths -delay_type max] 0]
puts "FAT_TIME W=$W WNS=$wns WHS=$whs LL=[get_property LOGIC_LEVELS $p] DATADELAY=[get_property DATAPATH_DELAY $p]"
puts "FAT_DONE W=$W"
