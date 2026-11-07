# ⛔ THE MEASUREMENT THIS BRANCH EXISTS FOR. OOC synthesis reported WHS +0.109, but OOC
#   hold is NOT routed hold -- M08's 216 passed synthesis and then failed routed hold by
#   56 ps on 116 of 367,180 endpoints, with data 0.212 ns against 0.367 ns of CLOCK SKEW
#   at Logic Levels 0. A free tick is faster than its own clock tree.
# ⇒ place and route stack72 with a real clock and read WHS off the ROUTED design.
set W 8
set PER $::env(PERNS)
foreach f {dipole_cert.sv} { read_verilog -sv /home/huckleberry/Desktop/icosian-216-machine/rtl/$f }
foreach f {cr_ports84.sv residual_taps.sv stack72.sv} { read_verilog -sv /dev/shm/h216/$f }
synth_design -top stack72 -part xck26-sfvc784-2LV-c -mode out_of_context -generic W=$W -flatten_hierarchy none -no_srlextract
create_clock -name clk -period $PER [get_ports clk]
set_property HD.CLK_SRC BUFGCTRL_X0Y0 [get_ports clk]
opt_design -quiet
place_design -quiet
phys_opt_design -quiet
route_design -quiet
set lut [llength [get_cells -hier -filter {REF_NAME =~ LUT*}]]
set ff  [llength [get_cells -hier -filter {REF_NAME =~ FD*}]]
set wns [get_property SLACK [get_timing_paths -delay_type max]]
set whs [get_property SLACK [get_timing_paths -delay_type min]]
puts "ROUTED per=$PER LUT=$lut FF=$ff WNS=$wns WHS=$whs"
set p [lindex [get_timing_paths -delay_type min] 0]
puts "ROUTED_HOLD per=$PER LL=[get_property LOGIC_LEVELS $p] DATA=[get_property DATAPATH_DELAY $p] SKEW=[get_property CLOCK_UNCERTAINTY $p] SRC=[get_property STARTPOINT_PIN $p] DST=[get_property ENDPOINT_PIN $p]"
if {$wns < 0} { puts "ROUTED_GATE per=$PER SETUP FAILED" } elseif {$whs < 0} { puts "ROUTED_GATE per=$PER HOLD FAILED" } else { puts "ROUTED_GATE per=$PER PASS" }
puts "ROUTE-DONE per=$PER"
