`timescale 1ns/1ps
// SELF-CERTIFYING PERTURBATION READOUT for the two-buffer residual field.
// The controller reports only whether a child is ZERO. A point perturbation at term j
// leaves a two-slot dipole: child[j-1] = +d, child[j] = -phi*d. So the pair satisfies
//     child[j] == -phi * child[j-1]
// exactly, in Z[phi], with NO reference arm and NO stored copy. Each slot satisfying it
// is one located, self-certified perturbation; nonzero children with no satisfying slot
// means two perturbations OVERLAP -- detected, not located.
//
// -phi*(a,b) = -(b, a+b) = (-b, -a-b).  Negates and adds only. 0 DSP, no multiplier.
module dipole_cert #(parameter int W=32) (
  input  logic signed [W-1:0] pa, pb,   // child at the predecessor slot  (j-1)
  input  logic signed [W-1:0] ca, cb,   // child at this slot             (j)
  input  logic                pv, cv,   // their validity bits
  output logic                cert,     // this slot is the tail of an isolated dipole
  output logic                active    // either slot is nonzero
);
  wire signed [W-1:0] na = -pb;          // (-phi * (pa,pb)).a
  wire signed [W-1:0] nb = -pa - pb;     // (-phi * (pa,pb)).b
  wire pnz = (pa != '0) || (pb != '0);
  wire cnz = (ca != '0) || (cb != '0);
  assign active = (pv & pnz) | (cv & cnz);
  assign cert   = pv & cv & pnz & (ca == na) && (cb == nb);
endmodule
