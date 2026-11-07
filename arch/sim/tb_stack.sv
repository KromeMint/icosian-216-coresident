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
  task push(int p, int v); begin wr_pair=p; wr_lane=v; wr_shift=1; @(posedge clk); wr_shift=0; @(posedge clk); end endtask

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

    // ---- 2. NEG CONTROL: nothing written -> no FIELD stack is live -> no cert.
    // ⛔ pair_used IS NO LONGER 0 HERE, AND THAT IS THE POINT: MAGPAIR (bit 3) is
    //   STRUCTURALLY ALWAYS LIVE, because a balanced magnitude IS all-zero and must
    //   certify rather than abstain. 6'b001000 = 8. any_cert must STILL be 0 -- the
    //   vacuity guard moved to pair_fieldlive precisely so this stays true.
    chk("NEG: any_cert with all stacks null", any_cert, 0);
    chk("NEG: pair_used == MAGPAIR only (8)", pair_used, 8);
    chk("NEG: the magnitude CERTIFIES at balance", pair_ok[3], 1);

    // ---- 3. PUSH A VALID DIPOLE into pair 0 and check THAT PAIR certifies.
    //    the chain shifts head-first, so push lanes in REVERSE: r3,r2,r1,r0
    //    a dipole: r1 == -r0. choose r0=5, r1=-5=251, and lineage lanes consistent:
    //    r2 = r1-r0 = -10, r3 = r2-r1 = -5
    push(0, 8'she_fb);     // r3 = -5
    push(0, 8'shf6);       // r2 = -10
    push(0, 8'shfb);       // r1 = -5
    push(0, 8'sh05);       // r0 = +5
    @(posedge clk);
    $display("--- after pushing a dipole into pair 0: pair_used=%b pair_ok=%b certs=%0d",
             pair_used, pair_ok, $countones(cert));
    chk("pair 0 is now USED",      pair_used[0], 1);
    chk("pair 0 CERTIFIES",        pair_ok[0],   1);
    // bit 3 (MAGPAIR) is always live, so 5:1 reads 6'b00100 >> 1 = 4, not 0.
    chk("pairs 1,2,4,5 still unused", {pair_used[5:4], pair_used[2:1]}, 0);
    chk("MAGPAIR still live and balanced", {pair_used[3], pair_ok[3]}, 3);

    // ---- 4. CONTROL: push a BROKEN stack into pair 1 -> that pair must FAIL
    push(1, 8'sh01); push(1, 8'sh01); push(1, 8'sh01); push(1, 8'sh07);
    @(posedge clk);
    $display("--- after a BROKEN stack into pair 1: pair_used=%b pair_ok=%b", pair_used, pair_ok);
    chk("pair 1 is USED",            pair_used[1], 1);
    chk("CONTROL: pair 1 FAILS",     pair_ok[1],   0);
    chk("pair 0 still certifies",    pair_ok[0],   1);

    // ---- 5. the SPARE abstains: never written, must stay unused and not veto
    chk("SPARE (pair 5) unused",     pair_used[5], 0);

    // ---- 6. readback: the console can see each chain head
    $display("--- rd_head per pair: %h", rd_head);
    chk("rd_head[0] == last pushed to pair 0", rd_head[0*W +: W], 8'sh05);

    $display("=== %s (%0d errors) ===", errs==0?"PASS":"FAIL", errs);
    $finish;
  end
endmodule
