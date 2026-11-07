// mag_norm.sv -- THE MAGNITUDE PAIR'S VERDICT, and its correction.
//
// The CO, on the magnitude: "a constant static mag value exists at every node, and it is a
// scale of phi... so magnitude becomes a kind of vector value that TELLS YOU WHAT TO DO WITH
// THE INJECTION to get the normalization to be proper." This module is that sentence.
//
// ⛔ WHAT IT REPLACES. rtl/norm_cert.sv computes the genuine square per node:
//      na = sum(a^2+b^2)   nb = sum(2ab+b^2)   ok = (na==4)&&(nb==0)
//    = 12-16 WxW multiplies and two 2W adder trees, PER NODE.
//    MEASURED in arch/magnitude.py off HIS machine_init.hex:
//      * na==4 && nb==0 on 120/120 carrier vertices
//      * scaling a vertex by phi^m scales the norm by phi^(2m) -- the exponent arrives
//        DOUBLED, so it is ALWAYS EVEN, so the "square root" is an integer halving.
//        ⇒ THERE IS NO SQUARE ROOT CIRCUIT. I priced one; that was wrong. m -> -m is an ADD.
//      * nb==0 <=> m==0 over m in [-30,30]. Nothing else cancels the phi-lane.
//    ⇒ the verdict is a ZERO-TEST ON THE EXPONENT, carried here as a table read for the
//      console's benefit. (Structural claim; LUT/DSP for this module NOT MEASURED.)
//
// ⛔⛔ AND na==4 ALONE IS NOT THE TEST. It ALIASES AT m=1: 4*phi^2 = (4,4). The a-lane reads
//    "normalized" while the phi-lane does not. That is the CO's "sqrt(phi) when you inject a
//    magnitude of phi^2?" -- phi^2 is the trap, and it is why norm_cert tests BOTH lanes.
//    THE PHI-LANE IS THE DISCRIMINATOR. tb_magcert names this as a control.
`default_nettype none

module mag_norm #(
    parameter int EXPW  = 6,     // signed phi-exponent: 5 bits + sign covers |m| <= 15
    parameter int LIMBW = 25     // MUST equal the generated MAG_LIMBW
) (
    input  var logic signed [EXPW-1:0]  m,         // the injected exponent (the DIFFERENCE)
    output var logic signed [LIMBW-1:0] na, nb,    // norm = na + nb*phi = 4*phi^(2m)
    output var logic                    ok,        // normalized <=> the phi-lane cancelled
    output var logic signed [EXPW-1:0]  m_fix,     // WHAT TO DO: renormalize by phi^m_fix
    output var logic                    in_range   // the table's domain; 0 => NOT MEASURED
);
  `include "mag_table.vh"

  // ⛔ the generated width is the authority, not this port default. My hand arithmetic said
  //   24 bits and magnitude.py's own check failed it: max |limb| is 5,385,076 -> 25 signed.
  if (LIMBW != MAG_LIMBW)
    $error("mag_norm: LIMBW does not match the generated MAG_LIMBW -- regenerate mag_table.vh");

  localparam int IW = (EXPW > 8) ? EXPW + 1 : 9;
  wire signed [IW-1:0] mi = EXPW'(m);

  // ⚑ in_range is reported, never silently clamped. An out-of-domain exponent is a
  //   NOT-MEASURED, not a zero -- a clamp would make a huge magnitude read as balanced.
  assign in_range = (mi >= -MAG_MEXP) && (mi <= MAG_MEXP);

  wire [$clog2(2*MAG_MEXP+1)-1:0] idx = in_range ? (mi + MAG_MEXP) : '0;
  assign na = in_range ? MAG_NA[idx] : '0;
  assign nb = in_range ? MAG_NB[idx] : '0;

  // THE VERDICT. The phi-lane, and only the phi-lane.
  assign ok = in_range && (nb == '0);

  // "what to do with the injection": undo it. An exponent NEGATE, 0 multiplies, 0 DSP.
  assign m_fix = -m;

endmodule

`default_nettype wire
