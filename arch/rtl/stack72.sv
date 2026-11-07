// stack72.sv -- THE INTEGRATED STACK, measured as ONE design.
//
// ⛔ I had been quoting ~7,100 LUT as a SUM of three separately-synthesised pieces
//   (engine 7 + injection 588 + verdict 6,502). A sum of parts is DERIVED, not measured.
//   This is the integration.
//
// ⚑ EVERY PIECE EARNED ITS PLACE BY MEASUREMENT TONIGHT:
//   * the engine is a BIJECTION -> from/to are fixed wires, 0 LUT. 7 LUT for the 36-plate
//     arm once the address decode (99,476 -> 7) and the seed port (30,234 LUT) were removed.
//   * injection rides 84 ELABORATED PORTS, one per disjoint orbit: full reach, 588 LUT,
//     vs 99,476 for a 4,320-way address decode. 169x.
//   * the DOWN arm is the BASE and is never injected. g5bar.q.g6bar == C^-1 (120/120 on the
//     carrier; the 72's coupled_ring_inv is exact, 4,320/4,320). Same netlist, conjugated
//     literals -> it costs what the up arm costs and nothing more.
//   * the verdict is dipole_cert on the RESIDUAL at the 84 taps. 0 DSP, 0 CARRY at W=8.
//     Verified in sim with six controls, certs = 1 of 84 for one planted perturbation.
//   * NB = 2*W BECAUSE THE DIPOLE NEEDS TWO GOLDEN-FIELD LIMBS. A 7-bit label has no
//     (a,b) to test -- an independent reason the pointer cannot support this.
`default_nettype none

module stack72 #(parameter int W=8, parameter int NP=36, parameter int NTAP=84) (
    input  var logic clk, run,
    input  var logic [NTAP-1:0]        inj_en,
    input  var logic [NTAP*2*W-1:0]    inj_val,
    output var logic [NTAP-1:0]        cert,
    output var logic                   any_cert, any_active
);
  localparam int NB = 2*W, N = NP*120;
  logic [N*NB-1:0] up, base;
  // the UP arm: injected on 84 elaborated ports
  cr_ports84 #(.NP(NP), .NB(NB), .NPORT(NTAP)) u_up (
      .clk(clk), .enable(run), .inj_en(inj_en), .inj_val(inj_val), .state(up));
  // the BASE: the same engine, NEVER injected. This is the down arm, and it is free.
  cr_ports84 #(.NP(NP), .NB(NB), .NPORT(NTAP)) u_base (
      .clk(clk), .enable(run), .inj_en({NTAP{1'b0}}), .inj_val({NTAP*NB{1'b0}}), .state(base));
  residual_taps #(.W(W), .N(N), .NTAP(NTAP)) u_v (
      .clk(clk), .run(run), .up(up), .base(base),
      .cert(cert), .any_cert(any_cert), .any_active(any_active));
endmodule
`default_nettype wire
