// twobody_pair.sv -- THE NATIVE TWO-BODY POTENTIAL. Nine literals, one select, no division.
//
// ⚑⚑⚑ CO 080930Z: "you are also going to need to look at the field equations to do better and
//   more native approach to two body physics sir." Read. C-PrimeFramework_FieldEquationsV_3,
//   F3/R6/R7: "|lambda_2| = phi/2 sets the rate (R6). The propagative tick transfers ONE HOP
//   PER TICK (A2b) with causal depth = diameter 5 (R7)... G_nat inherits the gap 1/(2phi^2)."
//
// ⇒⇒ THE DESIGN CALL, AND IT IS WHY THERE IS NO RELAXATION DATAPATH HERE:
//   the propagative tick is the one-hop map P = A/12, and the two-body potential is its
//   RESOLVENT. But the resolvent of a vertex-transitive graph is a CLASS FUNCTION -- NINE
//   values, exactly his "classes = 9" THEOREM row. So the relaxation belongs in the GENERATOR
//   (arch/twobody.py, exact in Fraction, zero residual, cross-checked against an independent
//   numpy pinv to 2.5e-15) and the hardware is a NINE-WAY SELECT.
//   ⛔ BUILDING THE RELAXATION AS A DATAPATH WOULD BE PRICING A MECHANISM THE GEOMETRY HANDS
//     OVER AS CONSTANTS -- the error I have now made five times. 12 adds per node per tick,
//     for numbers that are already known exactly.
//
// ⛔ WHAT THIS IS INDEXED BY: the separation SHELL, which is the real limb pair of
//   (seed^-1 . q) -- the same free decode causal_pair uses. The generator GATES that both
//   tables carry byte-identical keys, so they cannot drift apart. No address, no radial table,
//   no runtime select over a radius difference.
//
// ⛔ AND IT IS NOT 1/|dr|^2. Measured: the potential CHANGES SIGN at the belt (-1/30 at
//   <q0,qj> = 0) and an inverse square cannot. The separation law in M23 is exact and is a
//   DIFFERENT FUNCTION; it is not the interaction.
//
// ⛔ NOT CLAIMED, and these are HIS grades not mine: that this reproduces a MEASURED potential;
//   that the normalisation is right -- G_nat is a DEFINITION in his own table and kappa's
//   gravity reading is graded CONJECTURAL by him. I am not upgrading either.
`default_nettype none

module twobody_pair #(
    parameter int W  = 8,     // limb width of the incoming real pair
    parameter int PW = 18     // signed width of the potential numerator (max |num| = 14804)
) (
    input  var logic signed [W-1:0]  re_a, re_b,   // real limb pair of (seed^-1 . q)
    output var logic signed [PW-1:0] pot_num,      // potential * TWOB_DEN, exact integer
    output var logic [3:0]           shell,        // 0..8, descending by inner product
    output var logic                 legal         // the pair is one of the NINE shells
);
  `include "twobody_table.vh"
  if (TWOB_N != 9) $error("twobody_pair: TWOB_N must be 9 -- the carrier has nine classes");
  // ⛔ a build-time guard that the table still fits the declared width. A silent truncation
  //   here would scale the whole potential and nothing downstream could tell.
  if (TWOB_NUM[0] >= (1 <<< (PW-1)) || TWOB_NUM[0] <= -(1 <<< (PW-1)))
    $error("twobody_pair: PW too small for TWOB_NUM -- widen it, do not let it wrap");

  logic signed [PW-1:0] p_c;
  logic [3:0]           s_c;
  logic                 l_c;
  always_comb begin
    p_c = '0; s_c = 4'd0; l_c = 1'b0;
    for (int i = 0; i < TWOB_N; i++)
      if (re_a == W'(TWOB_RE_A[i]) && re_b == W'(TWOB_RE_B[i])) begin
        p_c = PW'(TWOB_NUM[i]); s_c = 4'(i); l_c = 1'b1;
      end
  end
  assign shell = s_c;
  // ⛔ `legal` IS LOAD-BEARING, not decoration. The nine shells are the whole carrier, so a
  //   pair outside them means the value reaching this module is not a carrier separation -- a
  //   scale error, a stale read, an uninitialised lane. Reporting pot_num = 0 for an illegal
  //   input would be a SILENT ZERO FORCE, which is indistinguishable from "no interaction".
  assign legal   = l_c;
  assign pot_num = l_c ? p_c : '0;
endmodule
`default_nettype wire
