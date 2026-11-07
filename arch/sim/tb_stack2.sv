`timescale 1ns/1ps
// PROPER TEST. The first testbench covered the tick and per-pair certification. These are
// the three things it did NOT touch, each with a control that must fire.
module tb_stack2;
  localparam int W=8, LANES=4, NTAP=84, NPAIR=6, ORDER=180, CLK=1080;
  logic clk=0, go=0, arm_clear=0, wr_shift=0;
  logic [$clog2(NPAIR)-1:0] wr_pair=0;
  logic [W-1:0] wr_lane=0;
  logic [$clog2(CLK)-1:0] t; logic [$clog2(ORDER)-1:0] h180; logic [7:0] deg;
  logic [1:0] phi_trit; logic gsign, focus_now, any_cert, any_seen;
  logic [NPAIR*W-1:0] rd_head; logic [NTAP-1:0] cert, seen;
  logic [NPAIR-1:0] pair_ok, pair_used;
  // ⛔ the off-by-one was MY OBSERVATION POINT: `seen` is REGISTERED, so sampling it shows
  //   h180 one cycle AFTER the window. lag 9 -> read 10, lag 21 -> read 22, both +1.
  //   Sample `due` (the combinational schedule) to see the window itself.
  // ⛔ AND `|due` ORs ALL 84 STRINGS -- the 83 unwritten ones have lag 0, which IS a focus
  //   phase, so the aggregate fired at h180=0 every time and hid the signal. Sample the
  //   ONE string the lag was written into: due[0].
  manip_stack #(.W(W),.LANES(LANES),.NTAP(NTAP),.NPAIR(NPAIR),.ORDER(ORDER),.CLK(CLK)) dut (.*);
  always #5 clk=~clk;
  int errs=0;
  task chk(string s, logic [63:0] g, logic [63:0] w);
    if ($isunknown(g)) begin $display("  FAIL %s: X -- VACUOUS",s); errs++; end
    else if (g!==w) begin $display("  FAIL %s: got %0d want %0d",s,g,w); errs++; end
    else $display("  ok   %s = %0d",s,g);
  endtask
  // ⛔⛔ RACE, AND IT COST ME A FALSE "the injection does nothing". Deasserting wr_shift
  //   IMMEDIATELY after @(posedge clk) puts the write in the SAME TIME STEP as the edge, so
  //   two always_ff blocks in the DUT can sample DIFFERENT values of it -- the chain saw 1
  //   and shifted, the commit register saw 0 and never loaded. A standalone probe that held
  //   wr_shift for a whole cycle showed the DUT path was correct all along.
  //   ⇒ HOLD THE STROBE PAST THE EDGE: #1 before deasserting.
  task push(int p, logic [W-1:0] v); begin wr_pair=p; wr_lane=v; wr_shift=1; @(posedge clk); #1 wr_shift=0; @(posedge clk); end endtask

  initial begin
    repeat(2) @(posedge clk); go=1; @(posedge clk);

    // ================= TEST A: FIELD 3's FOCUS GATE against the measured schedule =====
    // measured focus ticks mod 30: 0,3,5,6,9,10,12,15,18,20,21,24,25,27 -- 14 of 30
    begin
      int hits=0, want=0; bit exp;
      for (int k=0;k<30;k++) begin
        @(posedge clk);
        exp = (t%30==0)||(t%30==3)||(t%30==5)||(t%30==6)||(t%30==9)||(t%30==10)||(t%30==12)
            ||(t%30==15)||(t%30==18)||(t%30==20)||(t%30==21)||(t%30==24)||(t%30==25)||(t%30==27);
        if (exp) want++;
        if (focus_now) hits++;
        if (focus_now !== exp) begin $display("  FAIL focus at t%%30=%0d: got %0b want %0b", t%30, focus_now, exp); errs++; end
      end
      $display("--- A: FIELD 3 gate: %0d focus windows seen, %0d expected, over 30 ticks", hits, want);
      chk("A: focus windows == 14", hits, 14);
    end

    // ================= TEST B: THE LAG SCHEDULES THE READ ============================
    // write a lag of 7 into string 0 (pair 4, lane 0) and a valid dipole into pair 0.
    // `due[0]` must assert ONLY when h180==7 AND focus_now. seen[] must latch there.
    begin
      int latched_at=-1;
      // pair 4 lane 0 of string 0 is the LAST thing shifted in, so push 4 lanes
      // ⛔ MY TEST WAS WRONG, NOT THE DESIGN. The focus set mod 30 is
      //   {0,3,5,6,9,10,12,15,18,20,21,24,25,27} -- verified in test A one test earlier --
      //   and 7 is NOT in it, so a lag of 7 can never coincide with a focus window.
      //   I chose lag values without checking them against the schedule I had just
      //   measured. 9 IS a focus phase.
      push(4, 8'h00); push(4, 8'h00); push(4, 8'h00); push(4, 8'd9);   // lag = 9, A FOCUS PHASE
      push(0, 8'shfb); push(0, 8'shf6); push(0, 8'shfb); push(0, 8'sh05);
      arm_clear=1; @(posedge clk); arm_clear=0; @(posedge clk);
      chk("B: latch cleared before the window", any_seen, 0);
      for (int k=0;k<400;k++) begin
        @(posedge clk);
        if (dut.due[0] && latched_at<0) latched_at = h180;
      end
      $display("--- B: the lag was 9 (a focus phase); the latch fired at h180=%0d", latched_at);
      chk("B: LAG SCHEDULED the read at h180 == 9", latched_at, 9);
    end

    // ================= TEST C: CONTROL -- a DIFFERENT lag moves the window ===========
    begin
      int latched_at=-1;
      push(4, 8'h00); push(4, 8'h00); push(4, 8'h00); push(4, 8'd21);  // lag = 21, ALSO a focus phase
      arm_clear=1; @(posedge clk); arm_clear=0; @(posedge clk);
      for (int k=0;k<400;k++) begin
        @(posedge clk);
        if (dut.due[0] && latched_at<0) latched_at = h180;
      end
      $display("--- C: lag changed to 21; the latch fired at h180=%0d", latched_at);
      chk("C: CONTROL -- the window MOVED to 21", latched_at, 21);
    end

    // ================= TEST D: a lag on a NON-FOCUS phase must NEVER fire ============
    // 1 is not in the focus set mod 30, so a lag of 1 can never coincide with focus_now
    begin
      int fired=0;
      push(4, 8'h00); push(4, 8'h00); push(4, 8'h00); push(4, 8'd1);
      arm_clear=1; @(posedge clk); arm_clear=0; @(posedge clk);
      for (int k=0;k<400;k++) begin @(posedge clk); if (dut.due[0]) fired=1; end
      $display("--- D: lag=1 (a NON-focus phase mod 30)");
      chk("D: a non-focus lag NEVER fires -- field 3 vetoes", fired, 0);
    end

    // ============ E: A SCHEDULE MUST NOT DRIFT ============
    // ⛔⛔ THIS TEST EXISTS BECAUSE A PLANTED FAULT WENT UNCAUGHT. I excluded the LAG and
    //   FIELD 3 from the difference advance, then planted "let them advance" and EVERY
    //   testbench still passed. Cause: a lag written as a single value is (9,0,0,0), which
    //   is a FIXED POINT of the advance -- it cannot drift, so the exclusion was invisible.
    //   ⇒ only a lag with a NON-ZERO derivative lane can see it, and that is reachable in
    //     practice: the console writes a FRAME, so a neighbour's lanes spill into the lag's.
    //   ⇒ WITHOUT the exclusion the read window walks every tick; WITH it, it stays put.
    begin
      int first_v, last_v;
      go = 0; @(posedge clk); go = 1; @(posedge clk);
      // lanes shift head-first, so push r3,r2,r1,r0: lag = 9 carrying d1 = 1
      push(4, 8'sh00); push(4, 8'sh00); push(4, 8'sd1); push(4, 8'sd9);
      arm_clear=1; @(posedge clk); arm_clear=0; @(posedge clk);
      #1 first_v = dut.lag_d_probe;
      for (int k=0;k<400;k++) @(posedge clk);
      #1 last_v = dut.lag_d_probe;
      $display("--- E: lag written as (9,1,0,0). schedule value first=%0d last=%0d",
               first_v, last_v);
      chk("E: the lag reads 9 at the start", first_v, 9);
      chk("E: A SCHEDULE DOES NOT DRIFT -- still 9 after 400 ticks", last_v, 9);
    end

    $display("=== %s (%0d errors) ===", errs==0?"PASS":"FAIL", errs);
    $finish;
  end
endmodule
