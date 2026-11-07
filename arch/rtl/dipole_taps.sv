// dipole_taps.sv -- dipole_cert AT THE TAPS. 84 certifiers, and the module takes
// ONLY THE 84 PAIRS OF WIRES, not the field.
//
// ⛔ MY FIRST VERSION TOOK THE WHOLE 25,920 x 2 x W FIELD AS A PORT -- 829,440 bits --
//   and the synthesis was killed at 540 s. Same mistake as the 138,240-bit `ov` that ran
//   the box out of RAM twice tonight. The verdict does not need the field: it needs the
//   tap node and its predecessor, which the ENGINE already has on wires.
//
// ⛔ WHY TAPS AND NOT PER-NODE, measured both ways:
//      string_cert (4 lanes)  one plate 5,988 LUT = 50 LUT/node
//      dipole_cert (2 limbs)  one plate 5,929 LUT = 49 LUT/node, DSP 0, CARRY 0
//    36 plates -> ~213,000 LUT = 182% of the part. The cost is the PER-NODE COMPARATOR.
// ⚑ And the geometry makes per-node unnecessary: all 4,320 sites reach a tap within 180
//   ticks (0 exceptions, worst case 179, median 25). 84 taps x 180 phases covers the
//   4,320 nodes 3.5x over, and the lag NAMES the tick.
`default_nettype none

module dipole_taps #(parameter int W=16, parameter int NTAP=84) (
    input  var logic [NTAP*W-1:0] pa, pb,   // the predecessor of each tap
    input  var logic [NTAP*W-1:0] ca, cb,   // each tap
    output var logic [NTAP-1:0]   cert,
    output var logic              any_cert,
    output var logic              any_active
);
  logic [NTAP-1:0] active;
  genvar n;
  generate
    for (n = 0; n < NTAP; n = n + 1) begin : dip
      dipole_cert #(.W(W)) u (
        .pa(pa[n*W +: W]), .pb(pb[n*W +: W]),
        .ca(ca[n*W +: W]), .cb(cb[n*W +: W]),
        .pv(1'b1), .cv(1'b1), .cert(cert[n]), .active(active[n]));
    end
  endgenerate
  // ⛔ ONE WIRE, not a census.
  assign any_cert = |cert;  assign any_active = |active;
endmodule
`default_nettype wire
