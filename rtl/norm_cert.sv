`timescale 1ns/1ps
// TASK 6 -- self-norm payload integrity check. Re<U,U> must be (4,0) on every carrier vertex.
//   (a + b*phi)^2 = (a^2 + b^2) + (2ab + b^2)*phi      [phi^2 = phi + 1]
// Both operands are the RUNTIME payload: these are genuine squares. This module PRICES that.
module norm_cert #(parameter int W=32) (
  input  logic signed [W-1:0] a0,b0,a1,b1,a2,b2,a3,b3,
  output logic signed [2*W-1:0] na, nb,
  output logic ok
);
  assign na = a0*a0 + b0*b0 + a1*a1 + b1*b1 + a2*a2 + b2*b2 + a3*a3 + b3*b3;
  assign nb = 2*a0*b0 + b0*b0 + 2*a1*b1 + b1*b1 + 2*a2*b2 + b2*b2 + 2*a3*b3 + b3*b3;
  assign ok = (na == 4) && (nb == 0);
endmodule
