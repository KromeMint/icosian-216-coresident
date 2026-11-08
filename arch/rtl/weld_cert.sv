// weld_cert.sv -- THE WELD CLOSES ON THE UP/DOWN MEETING, AGAINST FOUR LITERALS.
//
// CO: "the weld is the seam and the information is preserved through phi transform either on
// the inverse conjugate or the orthagonal."
//
// ⛔ WHAT I HAD WRONG: I read the seam as a BUS. rtl/cell6_inj.sv carries s2/s3/s4 at
//    [503:0] each -- 3,024 bits per cell in+out, x36 cells = 108,864 bits -- and I called
//    that "the weld". That is the WIRING. This module is the CLOSURE.
//
// ⚑ MEASURED (arch/weld.py, off HIS machine_init.hex and HIS tick), exact in Z[phi]:
//      Re<C(q), C^-1(q)> is CONSTANT across all 30 nodes of each closed loop:
//        loop 0: (2, 0) = +2     = 2*phi^0
//        loop 1: (0, 0) =  0     = ORTHOGONAL      <- nothing to carry here
//        loop 2: (2,-2) = -2/phi = -2*phi^-1
//        loop 3: (0,-2) = -2*phi = -2*phi^1
//    ⇒ FOUR LITERALS FOR THE WHOLE CARRIER. The up arm and the inverse-conjugate arm meet
//      at a signed power of phi, or orthogonally.
//
// ⛔ CONTROLLED, and my first control was VACUOUS: "it is a phi power" is true for 192 of 200
//    RANDOM permutations, because icosian inner products only ever take 8 values. The real
//    claim is CONSTANCY PER LOOP, and against 300 random permutations OF THE SAME CYCLE TYPE
//    (4 cycles of 30), ZERO are constant -- they give 7-8 distinct values per cycle.
//
// ⚑ THE DOWN ARM IS FREE: g5bar.q.g6bar == C^-1, measured 120/120, so it is the SAME NETLIST
//   with CONJUGATED ELABORATION LITERALS. This module therefore adds the inner product and
//   the compare, not a second engine.
// ⛔ NOT CLAIMED: that this lets the seam bus be deleted. The bus moves a PAYLOAD; this is the
//   CONDITION that payload must satisfy. Replacing a transfer with a certificate is a DESIGN
//   step, NOT MEASURED. And no synth/route/power exists for this module.
`default_nettype none

module weld_cert #(
    parameter int LW = 12,      // limb width of the runtime arm values
    parameter int TW = 4        // must equal the generated WELD_LIMBW
) (
    // the UP arm at this node: 4 quaternion components, each a + b*phi
    input  var logic signed [LW-1:0] up_a [0:3],
    input  var logic signed [LW-1:0] up_b [0:3],
    // the INVERSE-CONJUGATE arm at the SAME node (same netlist, conjugated literals)
    input  var logic signed [LW-1:0] dn_a [0:3],
    input  var logic signed [LW-1:0] dn_b [0:3],
    input  var logic [1:0]           loop_id,
    output var logic signed [2*LW+3:0] res_a, res_b,  // the RESIDUAL vs the loop's literal
    output var logic                 cert,            // residual == 0
    output var logic                 orth             // this loop is the ORTHOGONAL one
);
  `include "weld_table.vh"

  if (TW != WELD_LIMBW)
    $error("weld_cert: TW must match the generated WELD_LIMBW -- regenerate weld_table.vh");

  // Re<up,dn> in Z[phi]. (a+b.phi)(c+d.phi) = (ac+bd) + (ad+bc+bd).phi, phi^2 = phi+1.
  // ⚑ 4 components x 4 products = 16 multiplies. That is the honest structural cost; it is
  //   NOT 0, and I am not going to call it free because the down arm is free.
  logic signed [2*LW+3:0] ia, ib;
  always_comb begin
    ia = '0; ib = '0;
    for (int k = 0; k < 4; k++) begin
      ia += up_a[k]*dn_a[k] + up_b[k]*dn_b[k];
      ib += up_a[k]*dn_b[k] + up_b[k]*dn_a[k] + up_b[k]*dn_b[k];
    end
  end

  // THE CLOSURE: the meeting must equal this loop's literal. Residual zero or it is not closed.
  assign res_a = ia - (2*LW+4)'(WELD_A[loop_id]);
  assign res_b = ib - (2*LW+4)'(WELD_B[loop_id]);
  assign cert  = (res_a == '0) && (res_b == '0);
  assign orth  = WELD_ORTH[loop_id];

endmodule

`default_nettype wire
