`timescale 1ns/1ps
// one Fibonacci step = multiply by phi, constant passed as a PARAMETER
module fib_step_fwd #(parameter int W=32)
  (input logic clk, input logic signed [W-1:0] x,y,
   output logic signed [W-1:0] a,b, output logic ovf);
  logic signed [W-1:0] ca,cb; logic co;
  golden_mul_cp #(.W(W),.CA(0),.CB(1)) u (.x(x),.y(y),.ya(ca),.yb(cb),.ovf(co));
  always_ff @(posedge clk) begin a<=ca; b<=cb; ovf<=co; end
endmodule
// its exact inverse = multiply by phi^-1
module fib_step_inv #(parameter int W=32)
  (input logic clk, input logic signed [W-1:0] x,y,
   output logic signed [W-1:0] a,b, output logic ovf);
  logic signed [W-1:0] ca,cb; logic co;
  golden_mul_cp #(.W(W),.CA(-1),.CB(1)) u (.x(x),.y(y),.ya(ca),.yb(cb),.ovf(co));
  always_ff @(posedge clk) begin a<=ca; b<=cb; ovf<=co; end
endmodule
// the GENERAL golden multiply: both operands runtime. The control.
module gen_mul_ctl #(parameter int W=32)
  (input logic clk, input logic signed [W-1:0] x,y,c,d,
   output logic signed [W-1:0] a,b, output logic ovf);
  logic signed [W-1:0] ca,cb; logic co;
  golden_mul #(.W(W)) u (.a(x),.b(y),.c(c),.d(d),.ya(ca),.yb(cb),.ovf(co));
  always_ff @(posedge clk) begin a<=ca; b<=cb; ovf<=co; end
endmodule
