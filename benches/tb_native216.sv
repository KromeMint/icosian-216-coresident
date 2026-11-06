`timescale 1ns/1ps
module tb_native216;
  logic clk=0, rst=1, go=0, inj_en=0;
  logic [1:0] inj_loop=0; logic [6:0] inj_val=0;
  logic [15:0] chk; logic done; logic [6:0] tap0,tap1,tap2,tap3;
  native216 #(.EN_666(1), .EN_636(1)) dut(.*);
  always #5 clk=~clk;
  initial begin
    // SEPTEMBER FIX 2: reset held LOW the entire run -- the exact silicon condition
    rst=0;
    repeat(3) @(posedge clk);
    $display("power-up self-seed with reset NEVER asserted: tap0=%0d tap1=%0d tap2=%0d tap3=%0d",
             tap0,tap1,tap2,tap3);
    $display("  (expect the seeds 0, 2, 4, 18 -- the baked slot values)");
    @(negedge clk); go=1;
    for (int t=1;t<=31;t++) begin @(posedge clk); #1;
      if (t<=4 || t==15 || t==30 || t==31)
        $display("  t=%2d  taps = %3d %3d %3d %3d", t, tap0,tap1,tap2,tap3); end
    $display("period check: at t=30 the taps should be back to the seeds");
    @(negedge clk); go=0;
    // inject on loop 0 and watch the checksum move
    @(negedge clk); inj_en=1; inj_loop=0; inj_val=7'd99;
    @(posedge clk); @(negedge clk); inj_en=0; #1;
    $display("after injecting 99 on loop 0: tap0=%0d", tap0);
    $finish;
  end
endmodule
