// tb_lagcert.sv -- ⛔ THE CONTROL FOR A FIX I CLAIMED WITHOUT DEMONSTRATING.
// tb_stack2 samples `due`, which is the SCHEDULE and does not depend on `cert`.
// The LAGPAIR exclusion only changes `cert`. So tb_stack2 passing with AND without
// the fix proves nothing about it. This probes `seen = cert & due` directly, at a
// lag that IS a focus phase (9), so the schedule is not the variable.
`default_nettype none
module tb_lagcert;
  localparam int W=8, NPAIR=6, NTAP=84;
  logic clk=0, go=0, push=0, arm_clear=0;
  logic [2:0] wr_pair=0; logic [W-1:0] wr_lane=0;
  logic [10:0] t; logic [7:0] h180v, deg; logic [1:0] phi_trit;
  logic gsign, focus_now, any_cert, any_seen;
  logic [NPAIR*W-1:0] rd_head; logic [NTAP-1:0] certw, seenw;
  logic [NPAIR-1:0] pair_ok, pair_used;
  always #5 clk = ~clk;

  manip_stack #(.W(W), .NPAIR(NPAIR), .NTAP(NTAP)) dut (
    .clk(clk), .go(go), .arm_clear(arm_clear),
    .t(t), .h180(h180v), .deg(deg), .phi_trit(phi_trit), .gsign(gsign),
    .focus_now(focus_now), .wr_shift(push), .wr_pair(wr_pair), .wr_lane(wr_lane),
    .rd_head(rd_head), .cert(certw), .seen(seenw),
    .pair_ok(pair_ok), .pair_used(pair_used), .any_cert(any_cert), .any_seen(any_seen));

  // ⛔⛔ RACE, AND IT COST ME A FALSE "the injection does nothing". Deasserting wr_shift
  //   IMMEDIATELY after @(posedge clk) puts the write in the SAME TIME STEP as the edge, so
  //   two always_ff blocks in the DUT can sample DIFFERENT values of it -- the chain saw 1
  //   and shifted, the commit register saw 0 and never loaded. A standalone probe that held
  //   wr_shift for a whole cycle showed the DUT path was correct all along.
  //   ⇒ HOLD THE STROBE PAST THE EDGE: #1 before deasserting.
  task automatic pushv(input int p, input logic [W-1:0] v);
    begin wr_pair = p[2:0]; wr_lane = v; push = 1; @(posedge clk); #1 push = 0; @(posedge clk); end
  endtask

  int errs=0;
  task automatic chk(input string nm, input logic [63:0] got, input logic [63:0] want);
    begin
      if ($isunknown(got))      begin $display("  FAIL %s: X/Z", nm); errs++; end
      else if (got !== want)    begin $display("  FAIL %s: got %0d want %0d", nm, got, want); errs++; end
      else                      $display("  ok   %s = %0d", nm, got);
    end
  endtask

  int seen_ticks; logic cert0_at_due;
  initial begin
    repeat (4) @(posedge clk); go = 1; @(posedge clk);

    // a REAL difference stack into pairs 0..3 so those pairs legitimately certify:
    // a dipole is r1 == -r0, so (5, -5, 0, 0) certifies on the dipole arm.
    // ⛔ I USED TO PUSH A DIPOLE (5,-5,0,0) INTO PAIRS 0..2 HERE. That is now illegal
    //   stimulus: FIELD 1 has ZERO DOF so a non-zero difference vetoes, and a dipole is
    //   not even a FIXED POINT of the advance -- (5,-5,0,0) becomes (0,-5,0,0) after one
    //   tick. The STATIC state certifies on its own, so this testbench now isolates the
    //   LAG with no field stimulus at all, which is what it was always trying to do.
    // ⛔ PAIR 3 IS THE MAGNITUDE AND IT IS NOT A DIFFERENCE STACK. It carries a signed
    //   phi-exponent and certifies on ZERO (balance). Pushing the dipole (5,-5,0,0) into
    //   it means "magnitude phi^5, not renormalized", which MUST veto -- and did.
    //   Left BALANCED here so this testbench isolates the LAG, not the magnitude.
    //   The magnitude's own semantics are tested in tb_magcert.
    // the lag: 9, A FOCUS PHASE. As a schedule it is (9,0,0,0) -- NOT a dipole,
    // NOT a lineage. If pair 4 is certified like the others it VETOES cert[0].
    pushv(4, 8'h00); pushv(4, 8'h00); pushv(4, 8'h00); pushv(4, 8'd9);

    arm_clear = 1; @(posedge clk); arm_clear = 0;

    seen_ticks = 0; cert0_at_due = 0;
    for (int k = 0; k < 600; k++) begin
      @(posedge clk);
      if (dut.due[0]) begin
        if (certw[0]) cert0_at_due = 1;
        seen_ticks++;
      end
    end
    $display("--- lag=9 (a focus phase). due[0] asserted on %0d ticks of 600.", seen_ticks);
    $display("    pair_live[0] = %b   pair_cert[0] = %b   (bit 4 = the lag pair)",
             dut.pair_live[0], dut.pair_cert[0]);
    chk("due[0] fires (the schedule works either way)", seen_ticks > 0, 1);
    chk("CERT survives at the due tick -- the lag must NOT veto", cert0_at_due, 1);
    chk("the latch armed", seenw[0], 1);
    if (errs == 0) $display("=== PASS (0 errors) ==="); else $display("=== FAIL (%0d errors) ===", errs);
    $finish;
  end
endmodule
`default_nettype wire
