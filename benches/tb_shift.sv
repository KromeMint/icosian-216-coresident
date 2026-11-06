`timescale 1ns/1ps
module tb_shift;
  localparam int W=32;
  logic clk=0, rst=1; logic [1:0] op=0, lane=0;
  logic signed [W-1:0] seed_a=0, seed_b=0, head_a0, head_b0, tail_a0, tail_b0;
  logic [5:0] len0; logic [3:0] ovf_lane;
  fib_lane_shift #(.W(W)) dut(.*);
  always #5 clk=~clk;
  task automatic o(input int code,input int ln,input int a,input int b); begin
    @(negedge clk); op=code[1:0]; lane=ln[1:0]; seed_a=a; seed_b=b;
    @(posedge clk); @(negedge clk); op=0; end endtask
  initial begin
    repeat(3) @(posedge clk); @(negedge clk); rst=0; @(posedge clk);
    o(1,0,0,1);
    $display("SEED (0,1): head=(%0d,%0d) len=%0d", head_a0, head_b0, len0);
    $write("STEP head sequence:");
    for(int k=0;k<12;k++) begin o(2,0,0,0); $write(" (%0d,%0d)",head_a0,head_b0); end
    $display("");
    for(int k=0;k<40;k++) o(2,0,0,0);
    $display("after 52 total STEPs on a 30-cell lane: len0=%0d ovf=%b", len0, ovf_lane[0]);
    $display("head=(%0d,%0d)  tail=(%0d,%0d)", head_a0,head_b0,tail_a0,tail_b0);
    begin int ha,hb;
      ha=head_a0; hb=head_b0;
      o(3,0,0,0); $display("one BACK: head=(%0d,%0d) len=%0d", head_a0,head_b0,len0);
      o(2,0,0,0); $display("one STEP: head=(%0d,%0d) len=%0d  [was (%0d,%0d)]",
                           head_a0,head_b0,len0,ha,hb);
    end
    // clean-vs-clean control: no op must not move anything
    begin int h1,h2; h1=head_a0; repeat(20) @(posedge clk); h2=head_a0;
      $display("20 idle clocks with op=HOLD: head_a0 %0d -> %0d", h1, h2); end
    $finish;
  end
endmodule
