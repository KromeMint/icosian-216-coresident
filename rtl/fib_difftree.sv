`timescale 1ns/1ps
// TASK 4 -- String Mathematics on the native substrate, by SHIFT AND SUBTRACT only.
// The lane already holds its own history (cell c = phi^-c of the head). The first difference
// of a Fibonacci string is the string itself shifted:  delta Q[i] = Q[i-1].
// So the difference tree needs NO binomial sum and NO serial difference array: adjacent cells
// ARE the adjacent differences. We expose:
//   d1   = cell0 - cell1     (the measured first difference)
//   pred = cell2             (what the recurrence says that difference must be)
//   res  = d1 - pred         (the RESIDUAL -- zero iff the recurrence holds here)
// Every port is a LITERAL cell index. No index, no mux, no multiply.
module fib_difftree #(parameter int W=32, parameter int NC=30) (
  input  logic signed [W-1:0] c0a, c0b,   // cell 0 (head)
  input  logic signed [W-1:0] c1a, c1b,   // cell 1
  input  logic signed [W-1:0] c2a, c2b,   // cell 2
  input  logic [5:0]          len,        // lane length -- the window must be FILLED
  output logic signed [W-1:0] d1a, d1b,   // first difference
  output logic signed [W-1:0] resa, resb, // recurrence residual
  output logic                window_valid, // len >= 3
  output logic                consistent  // window filled AND res == 0
);
  // golden subtract is componentwise -- no carry between the phi lanes
  assign d1a  = c0a - c1a;
  assign d1b  = c0b - c1b;
  assign resa = d1a - c2a;
  assign resb = d1b - c2b;
  // A zero residual over an UNFILLED window is 0-0-0 = 0, which reads clean on an empty
  // lane. That is a false pass of exactly the shape an unanchored grep gives. Gate it.
  assign window_valid = (len >= 6'd3);
  assign consistent   = window_valid && (resa == '0) && (resb == '0);
endmodule
