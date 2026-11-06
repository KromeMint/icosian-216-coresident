`timescale 1ns/1ps
module tb_difftree;
  localparam int W=32;
  logic clk=0, rst=1; logic [1:0] op=0, lane=0;
  logic signed [W-1:0] seed_a=0, seed_b=0, head_a0, head_b0, tail_a0, tail_b0;
  logic [5:0] len0; logic [3:0] ovf_lane;
  fib_lane_shift #(.W(W)) lane0(.*);
  always #5 clk=~clk;
  // tap cells 0,1,2 straight out of the lane array -- literal indices
  logic signed [W-1:0] d1a,d1b,resa,resb; logic consistent;
  fib_difftree #(.W(W)) dt (
    .c0a(lane0.ca[0][0]), .c0b(lane0.cb[0][0]),
    .c1a(lane0.ca[0][1]), .c1b(lane0.cb[0][1]),
    .c2a(lane0.ca[0][2]), .c2b(lane0.cb[0][2]),
    .d1a(d1a), .d1b(d1b), .resa(resa), .resb(resb), .consistent(consistent));
  task automatic o(input int code,input int a,input int b); begin
    @(negedge clk); op=code[1:0]; lane=0; seed_a=a; seed_b=b;
    @(posedge clk); @(negedge clk); op=0; end endtask
  initial begin
    repeat(3) @(posedge clk); @(negedge clk); rst=0; @(posedge clk);
    o(1,3,5);
    $write("STEP: (c0 | d1 | c2 | res | consistent)\n");
    for(int k=0;k<10;k++) begin
      o(2,0,0); #1;
      $display("  k=%0d  c0=(%0d,%0d)  d1=(%0d,%0d)  c2=(%0d,%0d)  res=(%0d,%0d)  cons=%b",
        k, lane0.ca[0][0],lane0.cb[0][0], d1a,d1b, lane0.ca[0][2],lane0.cb[0][2],
        resa,resb, consistent);
    end
    // perturb cell 1 directly -> the residual must leave zero
    $display("\nPERTURB cell1.a by +1 (a broken recurrence):");
    lane0.ca[0][1] = lane0.ca[0][1] + 1; #1;
    $display("  d1=(%0d,%0d)  res=(%0d,%0d)  cons=%b", d1a,d1b,resa,resb,consistent);
    lane0.ca[0][1] = lane0.ca[0][1] - 1; #1;
    $display("  restored:     res=(%0d,%0d)  cons=%b", resa,resb,consistent);
    $finish;
  end
endmodule
