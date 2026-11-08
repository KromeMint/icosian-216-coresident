// tb_causal.sv -- the CAUSAL pair, with the fault that distinguishes the CO's correction.
//
// ⛔⛔⛔ THE DECISIVE VECTOR, AND WHY IT EXISTS: depth=1 at t=0.
//   A CLAMPED design -- max(0, t - depth) -- gives causal_phase = 0, which AGREES with the
//   synchronous arm. The correct PHASE-OFFSET design gives (0 + 30 - 1) mod 30 = 29, which
//   does not. I was about to build the clamped one. THIS VECTOR IS THE ONLY THING IN THIS
//   FILE THAT WOULD HAVE CAUGHT ME, so it is first.
//
// ⛔ EXPECTED VALUES ARE HARDCODED FROM arch/causal.py's MEASUREMENT, not recomputed here.
//   A testbench that computes (t-depth) mod 30 to check (t-depth) mod 30 is checking my adder
//   against itself inside the box that is the suspect.
`timescale 1ns/1ps
`default_nettype none
module tb_causal;
  localparam int W=8, NC=30, CLK=1080;
  logic clk=0, go=0;
  logic signed [W-1:0] re_a, re_b;
  logic [$clog2(CLK)-1:0] t;
  logic [2:0] depth; logic legal;
  logic [$clog2(NC)-1:0] sync_phase, causal_phase;
  logic is_seed, agrees, ctl_ok;
  int fails = 0, checks = 0;

  causal_pair #(.W(W), .NC(NC), .CLK(CLK)) u (
    .clk(clk), .go(go), .re_a(re_a), .re_b(re_b), .t(t),
    .depth(depth), .legal(legal), .sync_phase(sync_phase),
    .causal_phase(causal_phase), .is_seed(is_seed), .agrees(agrees), .ctl_ok(ctl_ok));
  always #5 clk = ~clk;

  task automatic ck(string lbl, logic cond);
    checks++;
    if (!cond) begin $display("  FAIL %s", lbl); fails++; end
    else            $display("  ok   %s", lbl);
  endtask
  task automatic probe(int a, int b, int tt);
    re_a = W'(a); re_b = W'(b); t = tt[$clog2(CLK)-1:0]; #1;
  endtask

  initial begin
    go = 1'b1; t = '0; re_a = '0; re_b = '0;
    @(posedge clk); #1;

    $display("====== 1. THE DECISIVE VECTOR: depth=1 at t=0 ======");
    probe(0, 1, 0);
    ck("Re=(0,1) decodes to depth 1", depth == 3'd1);
    ck("causal_phase == 29, NOT 0 -- a CLAMPED design would read 0 here", causal_phase == 5'd29);
    ck("   and it therefore DISAGREES with the synchronous arm at t=0", agrees == 1'b0);
    ck("   sync_phase is still 0", sync_phase == 5'd0);
    ck("   two-sided control passes: depth!=0 MUST differ", ctl_ok == 1'b1);

    $display("====== 2. ALL NINE LEGAL SHELLS DECODE TO THE MEASURED DEPTH ======");
    probe( 2, 0, 0); ck("Re=( 2, 0) -> depth 0", depth==3'd0 && legal);
    probe( 0, 1, 0); ck("Re=( 0, 1) -> depth 1", depth==3'd1 && legal);
    probe( 1, 0, 0); ck("Re=( 1, 0) -> depth 2", depth==3'd2 && legal);
    probe(-1, 1, 0); ck("Re=(-1, 1) -> depth 2", depth==3'd2 && legal);
    probe( 0, 0, 0); ck("Re=( 0, 0) -> depth 3  (THE BELT)", depth==3'd3 && legal);
    probe( 1,-1, 0); ck("Re=( 1,-1) -> depth 3", depth==3'd3 && legal);
    probe(-1, 0, 0); ck("Re=(-1, 0) -> depth 4", depth==3'd4 && legal);
    probe( 0,-1, 0); ck("Re=( 0,-1) -> depth 4", depth==3'd4 && legal);
    probe(-2, 0, 0); ck("Re=(-2, 0) -> depth 5", depth==3'd5 && legal);

    $display("====== 3. AN ILLEGAL Re PAIR MUST NOT READ AS THE SEED ======");
    probe( 3, 0, 0);
    ck("Re=( 3, 0) is NOT a carrier shell -> legal == 0", legal == 1'b0);
    ck("   and is_seed == 0 though the decode defaulted depth to 0", is_seed == 1'b0);
    ck("   and ctl_ok == 0 -- an illegal input FAILS the control, it does not abstain", ctl_ok == 1'b0);
    probe( 0, 2, 0); ck("Re=( 0, 2) illegal -> legal == 0", legal == 1'b0);
    probe(-1,-1, 0); ck("Re=(-1,-1) illegal -> legal == 0", legal == 1'b0);

    $display("====== 4. HARDCODED PHASE VECTORS (oracle = arch/causal.py) ======");
    probe( 2, 0, 0);  ck("depth 0, t=0  -> causal 0",  causal_phase==5'd0);
    probe( 2, 0, 7);  ck("depth 0, t=7  -> causal 7",  causal_phase==5'd7);
    probe( 0, 0, 0);  ck("depth 3, t=0  -> causal 27", causal_phase==5'd27);
    probe( 0, 0, 2);  ck("depth 3, t=2  -> causal 29", causal_phase==5'd29);
    probe( 0, 0, 3);  ck("depth 3, t=3  -> causal 0",  causal_phase==5'd0);
    probe(-2, 0, 0);  ck("depth 5, t=0  -> causal 25", causal_phase==5'd25);
    probe(-2, 0, 4);  ck("depth 5, t=4  -> causal 29", causal_phase==5'd29);
    probe(-2, 0, 5);  ck("depth 5, t=5  -> causal 0",  causal_phase==5'd0);
    probe(-2, 0, 35); ck("depth 5, t=35 -> causal 0   (wraps with the family)", causal_phase==5'd0);
    probe(-2, 0,1079);ck("depth 5, t=1079 (CLK-1) -> causal 24", causal_phase==5'd24);

    $display("====== 5. THE SEED IS THE ONLY SHELL THAT EVER AGREES ======");
    begin
      int agree_cnt; logic ok_all;
      agree_cnt = 0; ok_all = 1'b1;
      for (int tt = 0; tt < NC; tt++) begin
        probe(2, 0, tt);
        if (agrees) agree_cnt++;
        if (!ctl_ok) ok_all = 1'b0;
      end
      ck("the seed agrees at all 30 phases", agree_cnt == NC);
      ck("and its control holds at all 30 phases", ok_all);
      agree_cnt = 0; ok_all = 1'b1;
      for (int tt = 0; tt < NC; tt++) begin
        probe(0, 0, tt);
        if (agrees) agree_cnt++;
        if (!ctl_ok) ok_all = 1'b0;
      end
      ck("the BELT (depth 3) agrees at ZERO of 30 phases -- the offset never aliases",
         agree_cnt == 0);
      ck("and its control holds at all 30 phases too (two-sided)", ok_all);
    end

    $display("====== 6. go=0 MUST NOT LEAVE X ON ANYTHING THE VERDICT READS ======");
    go = 1'b0; probe(0, 0, 4); @(posedge clk); #1;
    ck("no X on depth/legal/causal_phase/ctl_ok with go low",
       !$isunknown(depth) && !$isunknown(legal) && !$isunknown(causal_phase) && !$isunknown(ctl_ok));
    go = 1'b1; @(posedge clk); #1;

    $display("");
    if (fails != 0) $display("=== FAIL tb_causal: %0d checks, %0d FAILED", checks, fails);
    // ⛔ "0 FAILED" HERE FLIPPED THE WHOLE SUITE TO FAILED. run_sim.sh matched
    //   `case "$v" in *FAIL*)`, and the word FAILED inside a PASS line matched it.
    //   The harness is also tightened, but a verdict line must never contain the
    //   failure token on the success path.
    else            $display("=== PASS tb_causal: %0d checks, 0 errors", checks);
    $finish;
  end
endmodule
`default_nettype wire
