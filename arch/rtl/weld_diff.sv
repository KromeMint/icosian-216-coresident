// weld_diff.sv -- THE WELD CERTIFICATE IN DIFFERENCE FORM. 0 multiplies, 0 DSP.
//
// ⛔⛔⛔ THIS REPLACES weld_cert.sv, WHICH WAS WRONG TWICE OVER:
//   1. SYNTH-ILLEGAL. It formed Re<up,dn> from RUNTIME values -- 16 twelve-bit products --
//      and synthesised to 23 DSP48E2. The architecture claims 0 DSP. MEASURED, and my own
//      DSP gate had read 0 and PASSED it (PRIMITIVE_GROUP == DSP returns 0 in Vivado 2026.1;
//      REF_NAME =~ DSP* over-counts 9x by matching DSP48E2 leaf cells; REF_NAME == DSP48E2
//      is correct, and report_utilization is the witness).
//   2. LOGICALLY WEAKER THAN FREE. The inner product ALIASES: MEASURED, substituting
//      up-arm value 60 for 108 at node 0 yields the IDENTICAL meeting (2,0). So the
//      inner-product test ACCEPTS A WRONG VALUE. It is not a certificate.
//
// ⚑ THE DIFFERENCE FORM. CO 072120Z: the information is a function of DIFFERENCE, not static.
//   The static meeting is a per-loop LITERAL (arch/weld.py: +2 / 0=ORTHOGONAL / -2/phi /
//   -2*phi, each CONSTANT across all 30 nodes of its loop). The node carries only the
//   difference from it. ⇒ THE CERTIFICATE IS "THE DIFFERENCE IS ZERO", which is
//     * EXACT -- zero difference IS the static case, by construction
//     * STRICTLY STRONGER than the inner-product equality, since that aliases
//     * FREE -- an OR-reduce. No product, no DSP, no table read in the datapath.
//   ⛔ It is CONSERVATIVE: it rejects some states the inner product would accept. That is the
//     correct direction for a weld, and I am stating it rather than hiding it.
`default_nettype none

module weld_diff #(
    parameter int LW    = 12,   // limb width of a difference lane
    parameter int LANES = 4,    // quaternion components
    parameter int TW    = 4     // must equal the generated WELD_LIMBW
) (
    // the DIFFERENCE of the up arm from its static value, per component, two limbs
    input  var logic signed [LW-1:0] dup_a [0:LANES-1],
    input  var logic signed [LW-1:0] dup_b [0:LANES-1],
    // and of the inverse-conjugate (down) arm
    input  var logic signed [LW-1:0] ddn_a [0:LANES-1],
    input  var logic signed [LW-1:0] ddn_b [0:LANES-1],
    input  var logic [1:0]           loop_id,
    output var logic                 cert,      // the weld is closed at this node
    output var logic                 orth,      // this loop's static meeting is ORTHOGONAL
    output var logic [2*LANES-1:0]   broke_up,  // WHICH lane/limb of the up arm is non-zero
    output var logic [2*LANES-1:0]   broke_dn,
    output var logic signed [TW-1:0] lit_a, lit_b   // the loop's static literal, for the console
);
  `include "weld_table.vh"

  if (TW != WELD_LIMBW)
    $error("weld_diff: TW must match the generated WELD_LIMBW -- regenerate weld_table.vh");

  // ⚑ NO ARITHMETIC IN THE DATAPATH AT ALL. Just "is this lane disturbed".
  always_comb begin
    for (int k = 0; k < LANES; k++) begin
      broke_up[k]       = (dup_a[k] != '0);
      broke_up[LANES+k] = (dup_b[k] != '0);
      broke_dn[k]       = (ddn_a[k] != '0);
      broke_dn[LANES+k] = (ddn_b[k] != '0);
    end
  end

  assign cert = (broke_up == '0) && (broke_dn == '0);
  assign orth = WELD_ORTH[loop_id];
  // the literal is REPORTED, never recomputed -- that is the point of a static formula.
  assign lit_a = WELD_A[loop_id];
  assign lit_b = WELD_B[loop_id];

endmodule

`default_nettype wire
