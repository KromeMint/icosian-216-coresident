// tb_field2.sv -- THE ADVANCE, verified AT THE BOUNDARY, and FIELD 2's step literals.
//
// ⛔ WHY AT THE BOUNDARY. The advance is next(x_k) = x_k + x_{k+1}. Checking it with a
//    registered previous copy inside manip_stack would compare my adder against itself,
//    inside the box that is the suspect. Here it is checked the only way that means
//    anything: load FOUR NUMBERS, run the tick, and require lane 0 to reproduce n^3.
//    MEASURED in arch/field2.py: (0,1,6,6) -> 24 terms of n^3 exactly; control fires.
`default_nettype none
module tb_field2;
  localparam int W = 32, LANES = 4, NPAIR = 6, NTAP = 84, NT = 14;

  logic clk = 0, go = 0, arm_clear = 0, push = 0;
  logic [2:0] wr_pair = 0; logic signed [W-1:0] wr_lane = 0;
  logic [10:0] t; logic [7:0] h180, deg; logic [1:0] pt;
  logic gs, fn, any_cert, any_seen;
  logic [NPAIR*W-1:0] rd_head; logic [NTAP-1:0] certw, seenw;
  logic [NPAIR-1:0] pair_ok, pair_used;
  always #5 clk = ~clk;

  manip_stack #(.W(W), .NPAIR(NPAIR), .NTAP(NTAP)) dut (
    .clk(clk), .go(go), .arm_clear(arm_clear), .t(t), .h180(h180), .deg(deg),
    .phi_trit(pt), .gsign(gs), .focus_now(fn), .wr_shift(push), .wr_pair(wr_pair),
    .wr_lane(wr_lane), .rd_head(rd_head), .cert(certw), .seen(seenw),
    .pair_ok(pair_ok), .pair_used(pair_used), .any_cert(any_cert), .any_seen(any_seen));

  // ⛔⛔ RACE, AND IT COST ME A FALSE "the injection does nothing". Deasserting wr_shift
  //   IMMEDIATELY after @(posedge clk) puts the write in the SAME TIME STEP as the edge, so
  //   two always_ff blocks in the DUT can sample DIFFERENT values of it -- the chain saw 1
  //   and shifted, the commit register saw 0 and never loaded. A standalone probe that held
  //   wr_shift for a whole cycle showed the DUT path was correct all along.
  //   ⇒ HOLD THE STROBE PAST THE EDGE: #1 before deasserting.
  task automatic pushv(input int p, input logic signed [W-1:0] v);
    begin wr_pair = p[2:0]; wr_lane = v; push = 1; @(posedge clk); #1 push = 0; @(posedge clk); end
  endtask

  int errs = 0;
  task automatic chk(input string nm, input logic [63:0] got, input logic [63:0] want);
    begin
      if ($isunknown(got))   begin $display("  FAIL %s: X/Z", nm); errs++; end
      else if (got !== want) begin $display("  FAIL %s: got %0d want %0d", nm, got, want); errs++; end
      else                   $display("  ok   %s = %0d", nm, got);
    end
  endtask

  // load string 0's four lanes of pair `p`. The chain shifts HEAD-FIRST, so push in reverse.
  task automatic load4(input int p, input int a0, input int a1, input int a2, input int a3);
    begin pushv(p, a3); pushv(p, a2); pushv(p, a1); pushv(p, a0); end
  endtask

  int nbad; int seq [0:NT-1]; int d3;
  initial begin
    repeat (4) @(posedge clk); go = 1; @(posedge clk);

    // ============ A: THE ADVANCE REGENERATES n^3 FROM FOUR NUMBERS ============
    load4(0, 0, 1, 6, 6);
    arm_clear = 1; @(posedge clk); arm_clear = 0;        // live <= chain
    for (int n = 0; n < NT; n++) begin
      #1 seq[n] = dut.live[0][0][0];
      @(posedge clk);
    end
    nbad = 0;
    for (int n = 0; n < NT; n++) if (seq[n] != n*n*n) nbad++;
    $display("--- A: lane 0 over %0d ticks after loading (0,1,6,6):", NT);
    $display("      got  %0d %0d %0d %0d %0d %0d %0d %0d ...",
             seq[0],seq[1],seq[2],seq[3],seq[4],seq[5],seq[6],seq[7]);
    $display("      n^3   0 1 8 27 64 125 216 343 ...");
    chk("A: the advance reproduces n^3 from FOUR numbers", nbad, 0);

    // ============ B: CONTROL -- perturb d3 and it must DIVERGE ============
    go = 0; @(posedge clk); go = 1; @(posedge clk);
    load4(0, 0, 1, 6, 7);                                 // d3: 6 -> 7
    arm_clear = 1; @(posedge clk); arm_clear = 0;
    d3 = -1;
    for (int n = 0; n < NT; n++) begin
      #1 if (d3 < 0 && dut.live[0][0][0] != n*n*n) d3 = n;
      @(posedge clk);
    end
    $display("--- B: CONTROL, d3 perturbed 6->7");
    chk("B: it DIVERGES, and at term 3 as measured in Python", d3, 3);

    // ============ C: FIELD 2's STEP LITERALS CERTIFY ============
    // the four measured Z[phi] a-limbs are {0, -2, 2, 0}. A constant is a fixed point of
    // the advance, so loading (lit,0,0,0) must stay put AND certify.
    go = 0; @(posedge clk); go = 1; @(posedge clk);
    load4(1, -2, 0, 0, 0);                                // loop 1's literal: -2
    arm_clear = 1; @(posedge clk); arm_clear = 0;
    repeat (20) @(posedge clk);
    $display("--- C: field 2 loaded with the step literal -2. live=(%0d,%0d,%0d,%0d)",
             $signed(dut.live[1][0][0]), $signed(dut.live[1][0][1]),
             $signed(dut.live[1][0][2]), $signed(dut.live[1][0][3]));
    chk("C: a constant is a FIXED POINT of the advance", $signed(dut.live[1][0][0]), -2);
    chk("C: field 2 CERTIFIES on its measured literal", dut.pair_cert[0][1], 1);

    // ============ D: CONTROL -- a value that is NOT a step literal must FAIL ============
    go = 0; @(posedge clk); go = 1; @(posedge clk);
    load4(1, 7, 0, 0, 0);                                 // 7 is not in {0,-2,2}
    arm_clear = 1; @(posedge clk); arm_clear = 0;
    repeat (4) @(posedge clk);
    $display("--- D: CONTROL, field 2 loaded with 7 (not a measured step angle)");
    chk("D: field 2 REJECTS a non-literal step", dut.pair_cert[0][1], 0);
    chk("D: and it vetoes the string", certw[0], 0);

    // ============ E: CONTROL -- a literal value but NOT order 0 must FAIL ============
    go = 0; @(posedge clk); go = 1; @(posedge clk);
    load4(1, -2, 1, 0, 0);                                // right value, wrong ORDER
    arm_clear = 1; @(posedge clk); arm_clear = 0;
    #1;
    $display("--- E: CONTROL, field 2 = (-2,1,0,0): the literal, but order 1 not order 0");
    chk("E: field 2 REJECTS a non-constant step -- 'constant per loop' is the law",
        dut.pair_cert[0][1], 0);

    if (errs == 0) $display("=== PASS (0 errors) ===");
    else           $display("=== FAIL (%0d errors) ===", errs);
    $finish;
  end
endmodule
`default_nettype wire
