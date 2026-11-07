`timescale 1ns/1ps
// ⛔ A COST NUMBER FOR AN UNVERIFIED VERDICT IS WORTHLESS. Does it catch an injection,
//   and does it stay quiet without one? Both controls, in sim.
module tb_res;
  localparam int W=8, N=4320, NTAP=84;
  logic clk=0, run=1;
  logic [N*2*W-1:0] up, base;
  logic [NTAP-1:0] cert;
  logic any_cert, any_active;
  residual_taps #(.W(W),.N(N),.NTAP(NTAP)) dut (.*);
  always #5 clk=~clk;
  int errs=0;
  task chk(string s, bit g, bit w);
    if (g!==w) begin $display("  FAIL %s: got %0b want %0b", s,g,w); errs++; end
    else $display("  ok   %s = %0b", s, g);
  endtask
  initial begin
    // ---- NEGATIVE CONTROL: up == base everywhere -> residual is zero -> BALANCE
    for (int n=0;n<N;n++) begin
      up  [n*2*W +: 2*W] = {8'd0, 8'd0};
      base[n*2*W +: 2*W] = {8'd0, 8'd0};
    end
    @(posedge clk); @(posedge clk);
    chk("NEG CONTROL: up==base -> no residual -> quiet", any_active, 1'b0);
    $display("       certs=%0d of %0d", $countones(cert), NTAP);

    // ---- a non-zero but IDENTICAL field: still no residual. Catches a verdict that
    //      reads the field instead of the difference (which is the bug this replaces).
    for (int n=0;n<N;n++) begin
      up  [n*2*W +: 2*W] = {8'(n*7+3), 8'(n*37+11)};
      base[n*2*W +: 2*W] = {8'(n*7+3), 8'(n*37+11)};
    end
    @(posedge clk); @(posedge clk);
    chk("NEG CONTROL 2: identical NONZERO fields -> quiet", any_active, 1'b0);

    // ---- POSITIVE: plant a real dipole at tap 0 and its predecessor.
    //      d=(3,-2) at the predecessor, -phi*d = (2,-1) at the tap.
    begin
      int t0 = dut.TAP[0], p0 = dut.PRED[0];
      up[p0*2*W      +: W] = base[p0*2*W      +: W] + 8'sd3;
      up[p0*2*W+W    +: W] = base[p0*2*W+W    +: W] - 8'sd2;
      up[t0*2*W      +: W] = base[t0*2*W      +: W] + 8'sd2;
      up[t0*2*W+W    +: W] = base[t0*2*W+W    +: W] - 8'sd1;
      @(posedge clk); @(posedge clk);
      $display("    planted d=(3,-2) at pred node %0d, -phi*d=(2,-1) at tap node %0d", p0, t0);
      chk("POSITIVE: a real dipole is ACTIVE", any_active, 1'b1);
      chk("POSITIVE: and it CERTIFIES (located)", any_cert, 1'b1);
      $display("       certs=%0d of %0d, cert[0]=%0b", $countones(cert), NTAP, cert[0]);
    end

    // ---- a WRONG pair: active but must NOT certify
    begin
      int t0 = dut.TAP[0];
      up[t0*2*W +: W] = base[t0*2*W +: W] + 8'sd9;   // break the -phi relation
      @(posedge clk); @(posedge clk);
      chk("CONTROL: a non-dipole residual is ACTIVE", any_active, 1'b1);
      chk("CONTROL: and does NOT certify", cert[0], 1'b0);
    end
    $display("=== %s (%0d errors) ===", errs==0?"PASS":"FAIL", errs);
    $finish;
  end
endmodule
