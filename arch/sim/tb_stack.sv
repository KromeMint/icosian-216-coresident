`timescale 1ns/1ps
// ⛔ SYNTHESIS IS NOT CORRECTNESS. manip_stack met timing and had never been simulated.
module tb_stack;
  localparam int W=8, LANES=4, NTAP=84, NPAIR=6, ORDER=180, CLK=1080;
  logic clk=0, go=0, arm_clear=0, wr_shift=0;
  logic [$clog2(NPAIR)-1:0] wr_pair=0;
  logic [W-1:0] wr_lane=0;
  logic [$clog2(CLK)-1:0] t; logic [$clog2(ORDER)-1:0] h180; logic [7:0] deg;
  logic [1:0] phi_trit; logic gsign, focus_now, any_cert, any_seen;
  logic [NPAIR*W-1:0] rd_head;
  logic [NTAP-1:0] cert, seen;
  logic [NPAIR-1:0] pair_ok, pair_used;
  manip_stack #(.W(W),.LANES(LANES),.NTAP(NTAP),.NPAIR(NPAIR),.ORDER(ORDER),.CLK(CLK)) dut (.*);
  always #5 clk=~clk;
  int errs=0;
  // ⛔ WAS `int g, int w` -- X SILENTLY BECAME 0 and three controls passed vacuously.
  //   4-state logic, and X is an explicit FAILURE, not a pass.
  task chk(string s, logic [63:0] g, logic [63:0] w);
    if ($isunknown(g)) begin $display("  FAIL %s: got X (uninitialised) -- VACUOUS",s); errs++; end
    else if (g!==w)    begin $display("  FAIL %s: got %0d want %0d",s,g,w); errs++; end
    else $display("  ok   %s = %0d",s,g);
  endtask
  // ⛔⛔ RACE, AND IT COST ME A FALSE "the injection does nothing". Deasserting wr_shift
  //   IMMEDIATELY after @(posedge clk) puts the write in the SAME TIME STEP as the edge, so
  //   two always_ff blocks in the DUT can sample DIFFERENT values of it -- the chain saw 1
  //   and shifted, the commit register saw 0 and never loaded. A standalone probe that held
  //   wr_shift for a whole cycle showed the DUT path was correct all along.
  //   ⇒ HOLD THE STROBE PAST THE EDGE: #1 before deasserting.
  task push(int p, int v); begin wr_pair=p; wr_lane=v; wr_shift=1; @(posedge clk); #1 wr_shift=0; @(posedge clk); end endtask

  initial begin
    repeat(2) @(posedge clk); go=1; @(posedge clk);

    // ---- 1. THE TICK: one counter, every familial clock a read of it
    repeat(540) @(posedge clk);
    $display("--- tick after 541: t=%0d h180=%0d deg=%0d phi_trit=%0d gsign=%0b", t,h180,deg,phi_trit,gsign);
    chk("h180 == t mod 180", h180, t%180);
    chk("deg == t/3",        deg,  t/3);
    chk("phi_trit == (t/180) mod 3", phi_trit, (t/180)%3);
    // 540 ticks = 180 deg = the global antipode
    $display("    (540 ticks = 180 deg: deg here = %0d)", deg);

    // ---- 2. THE STATIC STATE CERTIFIES, AND THAT IS NOT A BUG.
    // ⛔⛔ I had a "NEG: any_cert with all stacks null == 0" check here and it was WRONG.
    //   An unwritten string IS the static geometry, and the static geometry is VALID:
    //   field 1 zero (zero DOF), field 2 at loop 3's measured literal (0,0), magnitude
    //   balanced. It MUST certify -- "0 defines a state of balance."
    //   ⇒ THE CONSEQUENCE: a control can no longer be an ABSENCE. Every control below is
    //     AN INJECTION THAT BREAKS A LAW.
    chk("STATIC: the unwritten machine certifies", any_cert, 1);
    // pair_used = the three LAW pairs: FLD1(0) | FLD2(1) | MAG(3) = 6'b001011 = 11.
    // FLD3(2), LAG(4) and SPARE(5) are SCHEDULES/NULL and never make a claim.
    chk("STATIC: the three LAW pairs are live (11)", pair_used, 11);
    chk("STATIC: all three certify",                 pair_ok[3:0], 4'b1111);
    chk("STATIC: the SPARE never claims",            pair_used[5], 0);
    chk("STATIC: FIELD 3 never claims (it is a schedule)", pair_used[2], 0);

    // ---- 3. CONTROL: FIELD 1 HAS ZERO DOF, so ANY non-zero difference is illegal.
    push(0, 8'sh00); push(0, 8'sh00); push(0, 8'sh00); push(0, 8'sh05);
    @(posedge clk); #1;
    $display("--- injected 5 into FIELD 1 (zero DOF): pair_used=%b pair_ok=%b certs=%0d",
             pair_used, pair_ok, $countones(cert));
    // ⛔ `any_cert` IS AN OR OVER 84 STRINGS. Injecting into string 0 cannot drop it -- the
    //   other 83 are static and still certify. Checking any_cert here was the SAME
    //   aggregate-masking error as sampling |due earlier. Check the STRING, and the count.
    chk("CONTROL: FIELD 1 rejects a non-zero difference", pair_ok[0], 0);
    chk("CONTROL: the INJECTED STRING stops certifying",  cert[0],    0);
    // ⛔ $countones into a 64-bit arg carried junk in the upper bits (read 2^33+83).
    //   Cast it. A checker that compares a polluted width is not comparing the quantity.
    chk("CONTROL: and exactly 83 of 84 still do",         32'($countones(cert)), 83);

    // ---- 4. and it RECOVERS when the injection is undone
    // ⛔ ONE zero is not a clear: the chain SHIFTS, so pushing a single 0 leaves (0,5,0,0)
    //   and FIELD 1 correctly still fails. Clearing a stack takes LANES pushes.
    push(0, 8'sh00); push(0, 8'sh00); push(0, 8'sh00); push(0, 8'sh00);
    @(posedge clk); #1;
    $display("--- FIELD 1 restored to zero: pair_ok=%b certs=%0d", pair_ok, $countones(cert));
    // ⛔⛔ AND HERE IS A REAL PROPERTY OF A SHIFT CHAIN THAT I HAD NOT RECKONED WITH:
    //   the chain is SHARED ACROSS STRINGS. Pushing 4 zeros to clear string 0 shifts the
    //   injected 5 into chain[0][4] -- which is STRING 1's lane 0. So string 0 recovers and
    //   STRING 1 NOW CARRIES THE DISPLACED INJECTION. pair_ok[0] is the AND over all 84
    //   strings, so it stays 0, correctly. The console writes a FRAME, not a string.
    chk("the INJECTED STRING recovers",        cert[0], 1);
    chk("and the 5 MOVED to string 1",         cert[1], 0);
    chk("so exactly 83 of 84 certify",         32'($countones(cert)), 83);

    // ---- 5. CONTROL: FIELD 2 rejects a step that is not one of the four MEASURED literals
    push(1, 8'sh00); push(1, 8'sh00); push(1, 8'sh00); push(1, 8'sh07);
    @(posedge clk); #1;
    $display("--- injected step 7 into FIELD 2 (not in {0,-2,2}): pair_ok=%b", pair_ok);
    chk("CONTROL: FIELD 2 rejects a non-measured step angle", pair_ok[1], 0);
    chk("CONTROL: and the injected string stops certifying",  cert[0],    0);
    // -2 is loop 1's measured literal. Four pushes, because the stack must be ORDER 0 --
    // one push would leave (-2,7,0,0), which is the right value at the WRONG order.
    // ⛔ PUSH ORDER: the chain shifts HEAD-FIRST, so the LAST value pushed lands in lane 0.
    //   Writing -2,0,0,0 produced (0,0,0,-2) -- the literal at lane 3, order 3 not order 0,
    //   correctly rejected. Push the lanes in REVERSE: r3,r2,r1,r0.
    push(1, 8'sh00); push(1, 8'sh00); push(1, 8'sh00); push(1, 8'shfe);
    @(posedge clk); #1;
    $display("    live[1][0] = %0d %0d %0d %0d", $signed(dut.live[1][0][0]),
             $signed(dut.live[1][0][1]), $signed(dut.live[1][0][2]), $signed(dut.live[1][0][3]));
    chk("FIELD 2 certifies on a MEASURED literal at string 0", dut.pair_cert[0][1], 1);

    // ---- 5. the SPARE abstains: never written, must stay unused and not veto
    chk("SPARE (pair 5) unused",     pair_used[5], 0);

    // ---- 6. readback: the console can see each chain head
    $display("--- rd_head per pair: %h", rd_head);
    // ⛔ this check USED to read rd_head[0] expecting 5, but step 4 pushes 0 back into
    //   pair 0 to prove recovery, so chain[0][0] is legitimately 0 by here. Retargeted to
    //   the last value actually written: -2 into FIELD 2. A check whose expectation is
    //   stale relative to the stimulus is not a check.
    // the last push to pair 1 is the -2 (lanes go in reverse, so the literal lands at
    // lane 0), and rd_head is the chain HEAD. ⛔ I had this at 0 for one run, from the
    // previous forward push order -- an expectation that trails the stimulus is not a check.
    chk("rd_head[1] == last pushed to pair 1 (-2)", $signed(rd_head[1*8 +: 8]), -2);

    $display("=== %s (%0d errors) ===", errs==0?"PASS":"FAIL", errs);
    $finish;
  end
endmodule
