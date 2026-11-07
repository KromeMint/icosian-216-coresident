// tb_reset.sv -- A ONE-CYCLE RESET MUST NOT LEAVE X IN THE VERDICT.
//
// ⛔⛔ THIS TESTBENCH EXISTS BECAUSE A PLANTED FAULT PASSED. The bug: `live` was loaded from
//    `chain` at !go, but the chain is CLEARED on that same edge, so live captured the
//    PRE-clear chain -- X at power-up. I fixed it, then planted the bug back, and the whole
//    suite PASSED. Cause: every other testbench holds !go for FOUR cycles, by which time
//    the chain has already settled to 0, so the X survives for exactly one edge and no test
//    ever samples it.
//    ⇒ A RESET LENGTH IS A TEST PARAMETER, NOT A DETAIL. One cycle is a realistic reset,
//      and it is the only one that can see this class of bug.
`default_nettype none
module tb_reset;
  localparam int W=8, NPAIR=6, NTAP=84;
  logic clk=0, go=0, arm_clear=0, wr_shift=0;
  logic [2:0] wr_pair=0; logic [W-1:0] wr_lane=0;
  logic [10:0] t; logic [7:0] h180, deg; logic [1:0] pt; logic gs, fn, ac, as;
  logic [NPAIR*W-1:0] rh; logic [NTAP-1:0] cert, seen; logic [NPAIR-1:0] pok, pus;
  always #5 clk = ~clk;
  manip_stack #(.W(W), .NPAIR(NPAIR), .NTAP(NTAP)) dut (
    .clk(clk), .go(go), .arm_clear(arm_clear), .t(t), .h180(h180), .deg(deg),
    .phi_trit(pt), .gsign(gs), .focus_now(fn), .wr_shift(wr_shift), .wr_pair(wr_pair),
    .wr_lane(wr_lane), .rd_head(rh), .cert(cert), .seen(seen),
    .pair_ok(pok), .pair_used(pus), .any_cert(ac), .any_seen(as));

  int errs = 0;
  task automatic chk(input string nm, input logic [63:0] got, input logic [63:0] want);
    begin
      if ($isunknown(got))   begin $display("  FAIL %s: X/Z", nm); errs++; end
      else if (got !== want) begin $display("  FAIL %s: got %0d want %0d", nm, got, want); errs++; end
      else                   $display("  ok   %s = %0d", nm, got);
    end
  endtask

  initial begin
    // EXACTLY ONE !go edge, then release. No warm-up.
    @(posedge clk);          // the single reset edge
    go = 1;
    @(posedge clk); #1;
    $display("--- A: ONE reset cycle only. cert=%0d'h%0h  live[0][0][0]=%0h",
             NTAP, cert, dut.live[0][0][0]);
    // ⛔ MY 5th INSTRUMENT ERROR IN THIS STRETCH. `chk` ALREADY fails on $isunknown of its
    //   argument, so passing $isunknown(cert) in wrapped the test twice -- and xsim returned
    //   the wrapped expression as unknown, so a CLEAN design read as X-contaminated.
    //   ⇒ pass the VALUE and let the 4-state === do the work. Do not pre-digest a signal
    //     before handing it to a checker that already checks for X.
    chk("A: cert is all-ones and X-free after a 1-cycle reset", cert, {NTAP{1'b1}});
    chk("A: live is 0 and X-free",                              dut.live[0][0][0], '0);
    chk("A: the static machine certifies on all 84 strings",    32'($countones(cert)), NTAP);
    chk("A: the three LAW pairs are live (11), X-free",         pus, 11);
    chk("A: all three LAW pairs certify, X-free",               pok[3:0], 4'b1111);

    // and it stays clean as the stacks advance
    repeat (50) @(posedge clk); #1;
    $display("--- B: after 50 more ticks: cert count = %0d", $countones(cert));
    chk("B: cert still all-ones and X-free", cert, {NTAP{1'b1}});
    chk("B: still 84 strings certifying (the static state is a fixed point)",
        32'($countones(cert)), NTAP);

    if (errs == 0) $display("=== PASS (0 errors) ===");
    else           $display("=== FAIL (%0d errors) ===", errs);
    $finish;
  end
endmodule
`default_nettype wire
