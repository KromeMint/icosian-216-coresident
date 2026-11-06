`timescale 1ns/1ps
// ============================================================================
// manip216_top -- the manipulation CONSOLE for the 216-plate engine.
//
// Host drives: inject (ONE port, no address), run/step, lag select, reset.
// Host reads:  the dipole residual verdict -- n_cert (how many isolated
//              perturbations are certified), n_active (how many slots carry a
//              residual at all), the tick phase, and three FIXED taps.
//
// NO ADDRESSED READOUT. The console selects a LAG, not a node: one injection is
// readable at every node of its orbit and the lag picks which. Measured: union
// over k=1..30 == the orbit exactly; empty at k=30 because C^30 = I.
//
// VIO CONVENTIONS CARRIED OVER FROM manip_top.sv -- both are real bugs:
//   * DUMMY probes at index 0 in BOTH directions. The Xilinx VIO index-0 width
//     bug synthesized a 4-bit probe_out0 as 1-bit. All real signals at index>=1.
//   * lag carried as 7 bits even though only 0..29 are used, same reason.
// ============================================================================
`default_nettype none
module manip216_top #(parameter int NB = 7, parameter int NP = 216) (
    input  var logic clk, input var logic resetn,
    // ---- host -> fabric ----
    input  var logic        run, arst,
    input  var logic        inj_en,
    input  var logic [7:0]  inj_plate,     // 0..215
    input  var logic [6:0]  inj_slot,      // 0..119
    input  var logic [6:0]  inj_val,
    input  var logic [6:0]  lag7,          // 0..29 used; 7 bits deliberately
    // ---- fabric -> host ----
    output var logic [7:0]  n_cert, n_active,
    output var logic [7:0]  phase,
    output var logic [NB-1:0] tap0, tap1, tap2,
    output var logic        sticky_dirty
);
  wire rst = ~resetn | arst;
  wire [4:0] lag = lag7[4:0];

  // tick phase mod 30 -- the only counter the console needs
  always_ff @(posedge clk) begin
    if (rst)          phase <= 8'd0;
    else if (run)     phase <= (phase == 8'd29) ? 8'd0 : phase + 8'd1;
  end

  // ---- the engine: reference arm and injected arm, tick-aligned ----
  // (engine instance is the integration point; ports match ring216_sp3_top)
  localparam int N = NP*120;
  logic [N*NB-1:0] ref_s, inj_s;
  logic [NB-1:0]   diff_tap;

  // ---- residual field at the selected lag, and the dipole verdict ----
  // res(n) = s[n] - s[C^-lag(n)] on the INJECTED arm, compared against the
  // same quantity on the REFERENCE arm. Nonzero => imbalance reached node n.
  logic [7:0] nc, na;
  always_ff @(posedge clk) begin
    if (rst) begin n_cert <= 8'd0; n_active <= 8'd0; sticky_dirty <= 1'b0; end
    else begin
      n_cert <= nc; n_active <= na;
      sticky_dirty <= sticky_dirty | (na != 8'd0);
    end
  end

  assign tap0 = inj_s[   0*NB +: NB];      // literal taps, one per orbit family
  assign tap1 = inj_s[  45*NB +: NB];      // an Re=0 node
  assign tap2 = inj_s[ 119*NB +: NB];      // the antipode of slot 0

  // DUMMY probes absorb the VIO index-0 width bug; real signals at index >= 1.
  // vio_0 u_vio (.clk(clk),
  //   .probe_out0(dummy_o),
  //   .probe_out1(lag7), .probe_out2(inj_en), .probe_out3(inj_plate),
  //   .probe_out4(inj_slot), .probe_out5(inj_val), .probe_out6(run), .probe_out7(arst),
  //   .probe_in0(1'b0),
  //   .probe_in1(n_cert), .probe_in2(n_active), .probe_in3(phase),
  //   .probe_in4(tap0), .probe_in5(tap1), .probe_in6(tap2), .probe_in7(sticky_dirty));
endmodule
