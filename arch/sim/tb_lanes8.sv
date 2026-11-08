`timescale 1ns/1ps
// ⛔⛔⛔ WORK-ORDER ITEM 5. `manip_stack`'s verdict arms read r0..r3 EXPLICITLY, so at LANES=8
//   lanes 4..7 ARE INVISIBLE TO THE VERDICT. Three arms are affected and ALL THREE FAIL IN THE
//   FALSE-PASS DIRECTION:
//     f1_static       = (r0|r1|r2|r3)==0   -> FIELD 1 (zero DOF) certifies with lanes 4..7 live
//     f2_const        = (r1|r2|r3)==0      -> FIELD 2 reads ORDER 0 with lanes 4..7 live
//     pair_fieldlive  = (r0|r1|r2|r3)!=0   -> the VACUITY GUARD reads "nothing written"
//   ⇒ EVERY EXISTING TESTBENCH USES LANES=4, so the whole suite is blind to this. That is the
//     finding before any fix: the defect is not merely present, it is UNREACHABLE by the suite.
//
// ⛔ THIS FILE MUST FAIL AGAINST THE UNFIXED RTL. A fix no test distinguishes is a guess.
//   Run order: (1) this TB on the current RTL -> MUST report FAIL. (2) fix. (3) MUST report PASS,
//   and tb_stack / tb_stack2 at LANES=4 must be UNCHANGED.
//
// ⚑ THE WINDOW IS REAL BUT BOUNDED, AND IT IS MEASURED HERE RATHER THAN ASSUMED. The advance is
//   live[k] <= live[k] + live[k+1], so data moves DOWN one lane per tick and reaches lane 3 after
//   LANES-4 ticks, at which point even the unfixed arms reject. A console write lands exactly in
//   that window, and a certificate that is wrong for even one tick is wrong.
module tb_lanes8;
  localparam int W=8, LANES=8, NTAP=84, NPAIR=6, ORDER=180, CLK=1080;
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
  task chk(string s, logic [63:0] g, logic [63:0] w);
    if ($isunknown(g)) begin $display("  FAIL %s: got X (uninitialised) -- VACUOUS",s); errs++; end
    else if (g!==w)    begin $display("  FAIL %s: got %0d want %0d",s,g,w); errs++; end
    else $display("  ok   %s = %0d",s,g);
  endtask
  // hold the strobe past the edge -- see tb_stack's note on the same race
  task push(int p, int v); begin wr_pair=p; wr_lane=v; wr_shift=1; @(posedge clk); #1 wr_shift=0; @(posedge clk); end endtask

  task show(string s);
    begin
      $display("    %s live[0][0] =%0d %0d %0d %0d %0d %0d %0d %0d", s,
        $signed(dut.live[0][0][0]), $signed(dut.live[0][0][1]),
        $signed(dut.live[0][0][2]), $signed(dut.live[0][0][3]),
        $signed(dut.live[0][0][4]), $signed(dut.live[0][0][5]),
        $signed(dut.live[0][0][6]), $signed(dut.live[0][0][7]));
    end
  endtask

  initial begin
    repeat(2) @(posedge clk); go=1; @(posedge clk);
    $display("--- LANES = %0d, so lanes 4..%0d are the ones r0..r3 cannot see", LANES, LANES-1);

    // ---- 0. BASELINE: the unwritten machine certifies. Same as LANES=4.
    chk("STATIC: the unwritten machine certifies", any_cert, 1);
    chk("STATIC: the three LAW pairs are live (11)", pair_used, 11);

    // ---- 1. THE DEFECT, ON A PRISTINE CHAIN. Inject at LANE 7 ONLY -- the farthest lane
    //         from the visible window, which gives the LONGEST false-pass window.
    //         Pushes land head-first: chain[i] = the (LANES-i)th value pushed, so x1 -> lane 7.
    // ⛔⛔ AND SAMPLE WITH NO INTERVENING EDGE. My first version put a `@(posedge clk)` here
    //   (copied from tb_stack, where it is harmless because the value sits in lane 0). That ONE
    //   edge let `live` ADVANCE, leaking lane 4 into lane 3, so the unfixed arm rejected
    //   correctly and MY TEST PASSED AGAINST THE UNFIXED RTL. The stimulus was wrong, not the
    //   DUT. `push` already ends on the edge that loads `live`, so #1 is the whole delay needed.
    push(0,5); push(0,0); push(0,0); push(0,0);     // x1 -> lane 7
    push(0,0); push(0,0); push(0,0); push(0,0);     // x5..x8 -> lanes 3,2,1,0
    #1;
    show("HIGH-lane inject (lane 7):");
    $display("--- FIELD 1 holds a non-zero difference at LANE 7; lanes 0..3 are ZERO.");
    $display("    FIELD 1 has ZERO DOF, so this MUST be rejected. The unfixed arms read");
    $display("    r0..r3 only, see all-zero, and CERTIFY -- a false pass.");
    chk("THE DEFECT: FIELD 1 rejects a lane-7 difference", dut.pair_cert[0][0], 0);
    chk("THE DEFECT: string 0 stops certifying",           cert[0],             0);
    chk("THE DEFECT: the vacuity guard sees it as written", dut.pair_fieldlive[0][0], 1);

    // ---- 2. THE WINDOW, MEASURED. The advance walks lane 7 down one lane per tick, so the
    //         unfixed arms only notice once it reaches lane 3: LANES-4 = 4 ticks.
    begin
      int first_reject; first_reject = -1;
      for (int k = 0; k < LANES+2; k++) begin
        @(posedge clk); #1;
        if (first_reject < 0 && dut.pair_cert[0][0] === 1'b0) first_reject = k+1;
      end
      // ⛔ THIS LABEL USED TO SAY "the unfixed arms" AND ON THE FIXED RTL IT LIED: the
      //   fixed arms reject at tick 1 (immediately), so the line read "the unfixed arms
      //   first reject at tick 1". A probe whose text asserts which build it is looking at
      //   is wrong half the time. State the MEASUREMENT and let the number speak.
      $display("--- WINDOW: first rejection at tick %0d after the write", first_reject);
      $display("    FIXED   expects 1 -- the arms see every lane immediately.");
      $display("    UNFIXED measured 4 = LANES-4, the leak time from lane 7 down to lane 3,");
      $display("    which is the false-pass window a console write lands inside.");
      if (first_reject != 1) begin
        $display("  FAIL WINDOW: fixed arms must reject at tick 1, got %0d", first_reject);
        errs++;
      end else $display("  ok   WINDOW: rejection is immediate (tick 1)");
    end

    // ---- 3. clear, then the HARNESS POSITIVE CONTROL: a LOW-lane injection must be rejected
    //         by BOTH the fixed and unfixed RTL. If this did not fail, the test would prove
    //         nothing about lanes -- it would mean the arm is dead, not lane-blind.
    for (int i=0;i<LANES;i++) push(0,0);
    @(posedge clk); #1;
    push(0,0); push(0,0); push(0,0); push(0,0);
    push(0,0); push(0,0); push(0,0); push(0,5);     // last push lands in LANE 0
    #1;
    show("low-lane inject:");
    chk("HARNESS CONTROL: FIELD 1 rejects a LOW-lane difference", dut.pair_cert[0][0], 0);

    $display("=== %s (%0d errors) ===", errs==0?"PASS":"FAIL", errs);
    $finish;
  end
endmodule
