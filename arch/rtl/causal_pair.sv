// causal_pair.sv -- THE CAUSAL / FAN-OUT FIELD. The SPARE pair, now named and used.
//
// ⚑⚑⚑ CO 080800Z: "The tick, it is literally the first injection... what we are doing is
//   beginning at step 1 like it is a real step 1 from a previously static state. But that
//   isn't the real nature of our model. The tick happens for the first node, that then
//   updates the next adjacent nodes, and those nodes have their first tick while the first
//   node has its second... Its a fan out." ⇒ KEEP the synchronous arm, ADD this one, and
//   compare them SIMULTANEOUSLY. Two perspectives on one carrier.
//
// ⚑⚑⚑ CO 080815Z, AND IT CHANGED THE DESIGN: "with my clock family, having a global clock
//   gives every node a global tick reference regardless of the local holonomy depth."
//   ⛔ I HAD WRITTEN AN ACTIVATION DELAY -- max(0, t - depth), with a "this node has not
//     started yet" state. THERE IS NO SUCH STATE. manip_stack's own header already says it:
//     "One counter; every familial clock is t mod N." DEPTH IS A PHASE OFFSET IN THE FAMILY.
//   ⇒ causal_phase = (t - depth) mod NC. No clamp, no activation gate, no comparator against
//     depth, no first-revolution special case. All four of those were mine and all four are
//     gone.
//   ⛔ AND THE CLAMP HAD FAKED A MEASUREMENT: I reported the collision count ramping
//     0->1->13->35->31->32 over t. THAT RAMP WAS THE CLAMP. Unclamped it is CONSTANT at 32,
//     which is what a time-invariant phase offset must give.
//
// ⛔⛔⛔ THIS PAIR IS READ-ONLY AND THAT IS A HARD CONSTRAINT, NOT A CAVEAT.
//   arch/rtl/manip_stack.sv's LAG section warned me in advance, verbatim:
//       "PER ORBIT (per-node lags break the bijection: 1 collision measured)."
//   The causal lag is PER NODE, and MEASURED (arch/causal.py): depth is NOT constant on a
//   C-orbit -- orbit 0 alone spans ALL SIX depths -- so per-orbit coarsening cannot rescue
//   it, it would erase the very wavefront that is the point. MEASURED: 32 OF 120 NODES
//   COLLIDE, at every one of the 30 phases.
//   ⇒ IF THIS MODULE'S OUTPUT IS EVER WIRED INTO THE TICK PATH IT SILENTLY DESTROYS STATE.
//     It is a COMPARISON ARM. It is read, never advanced into. Hence no state output here at
//     all: this module emits a phase index and a verdict, and nothing a carrier could latch.
//
// ⚑ THE STATIC ARM IS FREE, MEASURED, NOT ASSERTED: depth from the identity is a function of
//   Re(q) ALONE -- 9 legal real-limb pairs decode to 6 depths. The node already carries Re.
//   No ROM, no table, no address. [there-is-no-index-the-datum-is-its-own-address]
//   And depth(n) == depth_I(seed^-1 . n) on 120 OF 120 SEEDS, so an arbitrary injection site
//   is ONE golden_mul_cp by an elaboration constant and then this same decode.
//
//
// ⛔⛔⛔ CORRECTION, 080950Z, AFTER READING THE FIELD EQUATIONS (F3/R7). THIS MODULE IS **NOT**
//   THE FRAMEWORK'S PROPAGATIVE TICK, AND MUST NOT BE DESCRIBED AS ONE.
//   F3 verbatim: "The propagative tick transfers ONE HOP PER TICK (A2b) with causal depth =
//   diameter 5 (R7); the CROSS-SCALE ORDER-30 BEAT re-injects the deficit."
//   F3 names TWO mechanisms. The propagative tick is the ONE-HOP ADJACENCY TRANSFER. The
//   order-30 beat is C. THIS MODULE OFFSETS C BY THE DEPTH -- and causal.py measures that C is
//   NOT an adjacency step (0 of 120 land on a neighbour). So the DEPTH is his theorem and is
//   correct; the OPERATOR it is applied to is the order-30 beat, not the propagative tick.
//   ⇒ What this module is: a valid READ-ONLY comparison arm between the synchronous read and a
//     depth-offset read of the SAME order-30 operator. That is useful and it is tested.
//   ⇒ What it is NOT: F3's one-hop propagation. The one-hop relaxation's physical content is a
//     CLASS FUNCTION and lives in arch/twobody.py + arch/rtl/twobody_pair.sv as nine literals.
//   ⇒ ALSO HIS THEOREMS, NOT MY FINDINGS: "diameter 5 = causal depth of the temporal field"
//     and "classes = 9" are graded THEOREM rows in his table 1.2. I measured both
//     independently and first reported them as carrier properties I had found. The
//     measurements stand; the novelty did not.
// ⚑ THE FREE CONTROL: depth(seed) == 0, so the seed's causal phase IS t mod NC at every tick,
//   forever. Agreement at the seed is a positive control that costs nothing and CANNOT be
//   vacuous -- it is the one place the two arms must agree, so a dead comparator shows up.
`default_nettype none

module causal_pair #(
    parameter int W   = 8,      // limb width, matches manip_stack
    parameter int NC  = 30,     // ord(C). The causal offset lives mod this.
    parameter int CLK = 1080    // the tick top's period: 1080 = 180 x 3 x 2 BY CARRY
) (
    input  var logic                     clk, go,
    // the node under observation: its REAL LIMB PAIR, already pre-multiplied by seed^-1
    // upstream (golden_mul_cp, elaboration constants -- a wire and one add).
    input  var logic signed [W-1:0]      re_a, re_b,
    input  var logic [$clog2(CLK)-1:0]   t,          // THE GLOBAL TICK. One counter, shared.
    // ---------------- outputs: a phase index and a verdict. NOTHING a carrier can latch.
    output var logic [2:0]               depth,       // 0..5, the local holonomy depth
    output var logic                     legal,       // Re was one of the NINE carrier shells
    output var logic [$clog2(NC)-1:0]    sync_phase,  // t mod NC          -- the arm we have
    output var logic [$clog2(NC)-1:0]    causal_phase,// (t - depth) mod NC -- the new arm
    output var logic                     is_seed,     // depth == 0
    output var logic                     agrees,      // the two arms read the same phase
    output var logic                     ctl_ok       // THE FREE CONTROL: at the seed they
                                                      // MUST agree, at every tick, forever
);
  `include "causal_table.vh"
  if (NC < 2)            $error("causal_pair: NC must be >= 2");
  if (CAUSAL_DMAX >= NC) $error("causal_pair: depth must be smaller than ord(C) or the offset aliases");
  // ⛔ a build-time assertion that the generated table still describes a NON-bijection. If a
  //   future regeneration ever makes CAUSAL_COLL == 0, this pair would become safe to feed
  //   back -- and that is a DESIGN CHANGE that must be noticed, not inherited silently.
  if (CAUSAL_COLL == 0) $error("causal_pair: CAUSAL_COLL==0 -- the field is now a bijection. Re-read the read-only constraint before wiring anything.");

  // ================= THE STATIC ARM: a 9-way decode on the real limb pair =========
  // ⛔ NOT A LOOKUP BY NODE INDEX. The input is the node's OWN Re limbs, so this maps a value
  //   to a property of that value -- a function, not a name-to-place table.
  logic [2:0] dep_c;
  logic       leg_c;
  always_comb begin
    dep_c = 3'd0; leg_c = 1'b0;
    for (int s = 0; s < CAUSAL_NSHELL; s++)
      if (re_a == W'(CAUSAL_RE_A[s]) && re_b == W'(CAUSAL_RE_B[s])) begin
        dep_c = 3'(CAUSAL_DEPTH[s]); leg_c = 1'b1;
      end
  end
  assign depth = dep_c;
  // ⛔ `legal` IS NOT DECORATION. The nine shells are the whole carrier, so an Re pair outside
  //   them means the value reaching this observer is not a carrier vertex -- a scale error, a
  //   stale read, or an uninitialised lane. Reporting depth 0 for an illegal input would make
  //   garbage look like the seed, which is the ONE reading the control depends on.
  assign legal   = leg_c;
  assign is_seed = leg_c && (dep_c == 3'd0);

  // ================= THE PHASE OFFSET -- no clamp, no activation ==================
  // (t mod NC + NC - depth) mod NC keeps it non-negative without a conditional. The familial
  // form is t mod N and this is exactly that, offset.
  localparam int PW = $clog2(NC);
  // ⛔ WIDTHS MADE EXPLICIT. verilator flagged t%NC as a 32-bit MODDIV assigned into 5 bits,
  //   and tph+NC-dep_c as a 32-bit mix. It simulated correctly and that is exactly the danger:
  //   an implicit truncation that happens to be right is one parameter change from being wrong.
  localparam int TW = $clog2(CLK);
  wire [TW-1:0] tmod = t % TW'(NC);          // the familial form: t mod N, explicit width
  wire [PW-1:0] tph  = tmod[PW-1:0];
  wire [PW+1:0] off  = {2'b00, tph} + (PW+2)'(NC) - {{(PW-1){1'b0}}, dep_c};
  wire [PW+1:0] offm  = off % (PW+2)'(NC);   // SV cannot index a parenthesised expression
  assign sync_phase   = tph;
  assign causal_phase = offm[PW-1:0];
  assign agrees       = (causal_phase == sync_phase);

  // ================= THE CONTROL ==================================================
  // At the seed the offset is zero, so the arms must agree. Anywhere else with depth != 0
  // they must NOT, since a nonzero offset mod NC is never zero for depth in 1..DMAX < NC.
  // ⇒ this is a two-sided control: it catches a dead comparator AND a stuck offset.
  assign ctl_ok = !legal ? 1'b0
                : is_seed ?  agrees      // depth 0  => must agree
                          : !agrees;     // depth !=0 => must differ
endmodule
`default_nettype wire
