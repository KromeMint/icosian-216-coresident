`timescale 1ns/1ps
module tb_dt3;
  localparam int W=32;
  logic clk=0, rst=1; logic [1:0] op=0, lane=0;
  logic signed [W-1:0] seed_a=0, seed_b=0, head_a0, head_b0, tail_a0, tail_b0;
  logic [5:0] len0; logic [3:0] ovf_lane;
  fib_lane_shift #(.W(W)) L(.*);
  always #5 clk=~clk;
  logic signed [W-1:0] d1a,d1b,resa,resb; logic consistent, wv;
  fib_difftree #(.W(W)) dt (
    .c0a(L.ca[0][0]),.c0b(L.cb[0][0]),.c1a(L.ca[0][1]),.c1b(L.cb[0][1]),
    .c2a(L.ca[0][2]),.c2b(L.cb[0][2]),.len(len0),.window_valid(wv),
    .d1a(d1a),.d1b(d1b),.resa(resa),.resb(resb),.consistent(consistent));
  task automatic o(input int code,input int a,input int b); begin
    @(negedge clk); op=code[1:0]; lane=0; seed_a=a; seed_b=b;
    @(posedge clk); @(negedge clk); op=0; #1; end endtask
  initial begin
    repeat(3) @(posedge clk); @(negedge clk); rst=0; @(posedge clk); #1;
    $display("ON THE LIVE LANE, through SEED/STEP/BACK only -- no hierarchical pokes");
    $display("  after reset:        len=%0d res=(%0d,%0d) cons=%b wv=%b",len0,resa,resb,consistent,wv);
    o(1,3,5);
    $display("  SEED(3,5):          len=%0d res=(%0d,%0d) cons=%b wv=%b",len0,resa,resb,consistent,wv);
    o(2,0,0);
    $display("  STEP 1:             len=%0d res=(%0d,%0d) cons=%b wv=%b",len0,resa,resb,consistent,wv);
    o(2,0,0);
    $display("  STEP 2:             len=%0d res=(%0d,%0d) cons=%b wv=%b",len0,resa,resb,consistent,wv);
    for(int k=3;k<=10;k++) begin o(2,0,0);
      $display("  STEP %0d:             len=%0d res=(%0d,%0d) cons=%b wv=%b",k,len0,resa,resb,consistent,wv); end
    // RE-SEED mid-string: a legitimate broken recurrence through the real port
    o(1,7,11);
    $display("  RE-SEED(7,11):      len=%0d res=(%0d,%0d) cons=%b wv=%b  <- string destroyed",len0,resa,resb,consistent,wv);
    o(2,0,0); $display("  STEP:               len=%0d res=(%0d,%0d) cons=%b wv=%b",len0,resa,resb,consistent,wv);
    o(2,0,0); $display("  STEP:               len=%0d res=(%0d,%0d) cons=%b wv=%b  <- window refilled",len0,resa,resb,consistent,wv);
    // BACK below the window must break it again
    o(3,0,0); $display("  BACK:               len=%0d res=(%0d,%0d) cons=%b wv=%b",len0,resa,resb,consistent,wv);
    o(3,0,0); $display("  BACK:               len=%0d res=(%0d,%0d) cons=%b wv=%b",len0,resa,resb,consistent,wv);
    $finish;
  end
endmodule
