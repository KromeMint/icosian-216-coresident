// manip_stack.sv -- THE STACK: 3 field pairs + magnitude pair + 1 SPARE, full tick + lag.
//
// ⚑⚑⚑ THE FORM OF THE INFORMATION (CO 072120Z): a string-math quaternion operation is a
//   function of DIFFERENCE, not static. MEASURED: W=n^3 over 24 terms regenerates EXACTLY
//   from FOUR numbers (W0,d1,d2,d3)=(0,1,6,6); control fired (perturb d3 -> diverges at
//   term 8). A cubic string of ANY LENGTH is four numbers.
//   ⇒ SO EACH INJECT TOP CARRIES A 4-LANE DIFFERENCE STACK PER STRING, NOT A VALUE PER
//     NODE. 84 strings x 4 lanes x W, not 4,320 x 2 x W. 2,688 b vs 69,120 b.
//   ⇒ AND THERE IS NO PER-NODE PAYLOAD -- my whole night on node width was moot.
//
// ⚑ THE PAIRING (CO 072100Z): static = the geometry AS A FORMULA, inject = the manipulated
//   copy, the node carries only the DIFFERENCE. The static costs nothing (regenerable from
//   two literals) so THE REFERENCE ARM IS FREE -- which is why dipole_cert needs none.
//   "for each curvature field the pair becomes injectible because THE HOLONOMIES ARE
//   INDEPENDENT" -> a pair PER FIELD, not one global pair.
//
// ⛔⛔ THE CONSOLE WRITE IS A SHIFT CHAIN, NOT AN ADDRESSED WRITE. CO: "make it so adding
//   new width for additional potential injection tops to manipulate is not a world
//   deconstruction project." A 3-D array write with runtime indices is a decoder --
//   NPAIR*NTAP*LANES targets -- and an address costs 117x (measured: 99,476 LUT for a
//   4,320-way decode vs 588 for elaborated ports). A shift chain has NO decode at all:
//   ⇒ ADDING A PAIR IS `NPAIR+1`. Nothing else changes. No decoder grows.
`default_nettype none

module manip_stack #(
    parameter int W     = 8,     // bits per difference lane
    parameter int LANES = 4,     // (W, dW, d2W, d3W) -- the difference stack
    parameter int NTAP  = 84,    // = the orbit count. DERIVED, not chosen.
    parameter int NPAIR = 6,     // 3 fields + magnitude + tick-lag + 1 SPARE
    parameter int ORDER = 180,
    parameter int CLK   = 1080
) (
    input  var logic clk, go, arm_clear,
    // ---------------- TOP: THE TICK. One counter; every familial clock is t mod N.
    output var logic [$clog2(CLK)-1:0]   t,
    output var logic [$clog2(ORDER)-1:0] h180,
    output var logic [7:0]               deg,       // t/3 : 1 tick = 1/3 deg
    output var logic [1:0]               phi_trit,  // the x3 carry wheel
    output var logic                     gsign,     // the x2 carry wheel
    output var logic                     focus_now, // FIELD 3's gate: 14 of 30 windows
    // ---------------- THE CONSOLE WRITE PORT: a shift chain. No address.
    input  var logic                     wr_shift,  // one pulse = shift one lane in
    input  var logic [$clog2(NPAIR)-1:0] wr_pair,   // which pair's chain (NPAIR-wide, tiny)
    input  var logic [W-1:0]             wr_lane,
    // ---------------- readback: the chain head of every pair, so the console sees state
    output var logic [NPAIR*W-1:0]       rd_head,
    // ---------------- THE VERDICT
    output var logic [NTAP-1:0]          cert, seen,
    output var logic [NPAIR-1:0]         pair_ok,   // per TOP: did it certify?
    output var logic [NPAIR-1:0]         pair_used, // per TOP: is its stack non-null?
    output var logic                     any_cert, any_seen
);
  // ⛔ NPAIR=5 ELABORATED SILENTLY WITH lag==spare (both 4). Harmless -- both abstain --
  //   but ambiguous, and a silent degenerate config is how M09 happened. The CO's ask was
  //   that ADDING a pair be cheap (7/8/10 all elaborate, +1 LUT each); shrinking below the
  //   six named roles is not a supported direction, so it is now DECLARED, not discovered.
  if (NPAIR < 6) $error("manip_stack: NPAIR must be >= 6 (0-2 fields, 3 magnitude, 4 tick-lag, NPAIR-1 spare)");

  // ---- MEASURED off HIS machine_init.hex + regenerate_codebook.py (see arch/magnitude.py):
  //   * na==4 && nb==0 on 120/120 carrier vertices -- rtl/norm_cert.sv's premise holds
  //   * phi^n == (F_{n-1}, F_n) for ALL integer n, negative included
  //   * scaling a vertex by phi^k scales the norm by phi^(2k) -- so the injected exponent
  //     arrives DOUBLED, hence always EVEN, hence the "square root" is an integer halving.
  //     ⛔ THERE IS NO SQUARE ROOT CIRCUIT AND THERE NEVER WAS. I priced one; that was wrong.
  //     Renormalizing is m -> -m: an exponent ADD, 0 multiplies, 0 DSP.
  //   * nb==0 <=> m==0 over m in [-30,30], NOTHING else cancels the phi-lane
  //   ⛔ * na==4 ALONE ALIASES AT m=1: 4*phi^2 = (4,4). The a-lane reads "normalized" while
  //       the phi-lane does not. THAT is why norm_cert tests both, and it is the CO's
  //       "sqrt(phi) when you inject a magnitude of phi^2?" -- phi^2 is the trap.
  //   ⇒ THE MAGNITUDE VERDICT IS A ZERO-TEST ON THE EXPONENT LANE, not a norm. A 6-bit
  //     compare in place of 12-16 WxW multiplies. (Structural count; LUT/DSP NOT MEASURED.)
  localparam int MAGPAIR = 3;

  localparam int DEPTH = NTAP*LANES;          // 84 strings x 4 lanes per inject top

  // ---- FIELD 3 as a GATE, measured: the focus-shell entropy is EXACTLY 0 or 2 bits, and
  //      the focus ticks are 14 of 30. I had gated on field 2's refocus (2 of 30): 7x loss.
  localparam bit FOCUS [0:29] = '{
    1'b1,1'b0,1'b0,1'b1,1'b0,1'b1,1'b1,1'b0,1'b0,1'b1,
    1'b1,1'b0,1'b1,1'b0,1'b0,1'b1,1'b0,1'b0,1'b1,1'b0,
    1'b1,1'b1,1'b0,1'b0,1'b1,1'b1,1'b0,1'b1,1'b0,1'b0};

  // ---- WHICH PAIRS ARE LIVE. The spare is declared and NOT USED -- adding it costs the
  //      chain only, and flipping it live is a 1-bit change here.
  // ⛔⛔ THIS WAS A HARDCODED 6-ENTRY TABLE AND IT BROKE NPAIR=5 AND NPAIR=7 OUTRIGHT
  //   ("too many elements in subexpression" / "invalid assignment pattern"). That is
  //   precisely the "world deconstruction project" the CO said to avoid, and my own
  //   extensibility claim failed its own test. ⇒ LIVE IS A FORMULA, NOT A TABLE: the
  //   LAST pair is always the spare, every earlier one is live. Bumping NPAIR now
  //   touches nothing.
  //   pairs 0,1,2 = field 1/2/3 · 3 = magnitude · 4 = the tick-lag · NPAIR-1 = SPARE
  localparam int SPARE   = NPAIR-1;
  localparam int LAGPAIR = 4;

  // ================= THE TICK TOP =================================================
  // 1080 = 180 x 3 x 2 BY CARRY (a carrier is a carry, so the period is a PRODUCT, not an
  // lcm -- lcm(180,3,2)=180, which is the error I made). 540 ticks = 180 deg = the global
  // antipode; 3 ticks = 1 deg = pi/180.
  always_ff @(posedge clk)
    if (!go)            t <= '0;
    else if (t == CLK-1) t <= '0;
    else                 t <= t + 1'b1;
  assign h180     = t % ORDER;
  assign deg      = t / 3;
  assign phi_trit = (t / ORDER) % 3;
  assign gsign    = (t / (ORDER*3)) % 2;
  assign focus_now = FOCUS[t % 30];

  // ================= THE INJECT TOPS: one shift chain per pair =====================
  // ⛔ NO DECODER. `wr_pair` selects a chain enable (NPAIR wide, 3 bits at NPAIR=6); the
  //   lane shifts in at the head. Extending to NPAIR+1 adds ONE chain and widens a 3-bit
  //   select -- it does not touch anything else.
  logic [W-1:0] chain [0:NPAIR-1][0:DEPTH-1];
  genvar p, d;
  generate
    for (p = 0; p < NPAIR; p = p + 1) begin : pair
      wire push = wr_shift && (wr_pair == p[$clog2(NPAIR)-1:0]);
      // ⛔ the chains were UNINITIALISED and sim reported X on every unwritten pair --
      //   which my int-typed checker silently converted to 0, so three controls passed
      //   VACUOUSLY. Clear on !go so an unwritten top is provably null, not unknown.
      always_ff @(posedge clk)
        if (!go) begin
          for (int k = 0; k < DEPTH; k = k + 1) chain[p][k] <= '0;
        end else if (push) begin
          for (int k = DEPTH-1; k > 0; k = k - 1) chain[p][k] <= chain[p][k-1];
          chain[p][0] <= wr_lane;
        end
      assign rd_head[p*W +: W] = chain[p][0];
    end
  endgenerate

  // ================= THE LAG -- the INJECT half of the perm pair ===================
  // ⛔ CO: "lag is a tunable. it is itself supposed to be the 'inject' pairing for the tick
  //   perm top." You do NOT rewire the static top; you shift WHICH PHASE YOU READ.
  //   PER ORBIT (per-node lags break the bijection: 1 collision measured).
  //   Pair index 4 is the lag chain; its first lane per string is that orbit's lag.
  logic [NTAP-1:0] due;
  generate
    for (d = 0; d < NTAP; d = d + 1) begin : sched
      wire [W-1:0] lag_d = chain[LAGPAIR][d*LANES];
      assign due[d] = focus_now && (h180[W-1:0] == lag_d);
    end
  endgenerate

  // ================= THE VERDICT: a residual, latched as an EVENT ==================
  // ⛔ A POLL IS MEANINGLESS: off-balance is the NORMAL state away from a focus tick
  //   (measured: ~balance true at 178 of 180 phases). Latch, gated by the lag schedule.
  //   `cert` comes from the field pairs' residual -- dipole_cert reads a node AND ITS
  //   PREDECESSOR, which is a FIRST DIFFERENCE, so it is already in the difference form.
  // ⛔⛔ EVERY PAIR REPORTS TO THE COMPUTE STACK. CO 072130Z. Previously only pairs 0 and
  //   4 were read, so the other chains COLLAPSED -- measured FF ratio 0.339, which was the
  //   tool telling me the tops were not wired. An inject top nobody consults is not a top.
  // ⚑ Each pair is certified IN THE DIFFERENCE FORM: the static is a formula and is NOT
  //   stored, so in difference coordinates the static is ZERO and a nonzero stack IS the
  //   residual. dipole: child[j] == -phi*child[j-1] -> (-b, -a-b). Negates and adds, 0 DSP.
  logic [NPAIR-1:0] pair_cert  [0:NTAP-1];
  logic [NPAIR-1:0] pair_live  [0:NTAP-1];
  logic [NPAIR-1:0] pair_fieldlive [0:NTAP-1];   // the vacuity guard: FIELD pairs only
  generate
    for (d = 0; d < NTAP; d = d + 1) begin : verdict
      for (p = 0; p < NPAIR; p = p + 1) begin : percert
        wire [W-1:0] r0 = chain[p][d*LANES + 0];
        wire [W-1:0] r1 = chain[p][d*LANES + 1];
        wire [W-1:0] r2 = chain[p][d*LANES + 2];
        wire [W-1:0] r3 = chain[p][d*LANES + 3];
        // the dipole relation on the first two lanes...
        wire dip = (r1 == (-r0)) && (r0 != '0);
        // ...AND the lineage identity on the stack (d2 == delta d1, d3 == delta d2),
        // which is the self-propagation: a stack that does not obey it is corrupt.
        wire lin = ((r1 - r0) == r2) && ((r2 - r1) == r3);
        // ⛔⛔ NOT ALL PAIRS ARE THE SAME KIND, and I had certified them all alike.
        //   pairs 0..3 (field1/2/3 + magnitude) carry DIFFERENCE STACKS -> certify.
        //   pair LAGPAIR carries a SCHEDULE -> it is a CONTROL top, not a field.
        //   MEASURED CONSEQUENCE: writing lag=7 made pair 4's stack (7,0,0,0), which is
        //   neither a dipole nor a valid lineage, so a LIVE-and-failing pair VETOED
        //   cert[d] and the latch NEVER ARMED. Tests B and C failed; D passed vacuously.
        //   ⇒ the SPARE abstains because it is NULL; the LAG abstains because it is a
        //     DIFFERENT KIND. Both must be out of the rollup, for different reasons.
        // ⛔⛔⛔ AND THE MAGNITUDE IS A **THIRD** KIND -- I had it on the difference arm.
        //   It carries a signed phi-EXPONENT, and BALANCE IS EXPONENT ZERO. So for this
        //   pair ALL-ZERO IS THE PASS, the exact opposite of every other pair, and under
        //   the old rule a BALANCED magnitude went not-live and ABSTAINED. That made
        //   "the magnitude is normalized" indistinguishable from "the magnitude pair was
        //   never written" -- an M09-shaped pass, and the one thing this top exists to say.
        //   ⇒ MAGPAIR is ALWAYS LIVE (the CO: "a constant static mag value exists at every
        //     node"), and it certifies on zero. "There is no 0 in this machine: 0 defines
        //     a state of balance" -- this is that sentence as a gate.
        assign pair_cert[d][p] = (p == MAGPAIR) ? (r0 == '0) : (dip | lin);
        assign pair_live[d][p] = (p == LAGPAIR) ? 1'b0 :
                                 (p == MAGPAIR) ? 1'b1 :
                                 ((r0 != '0) | (r1 != '0) | (r2 != '0) | (r3 != '0));
        // ⛔ THE VACUITY GUARD CANNOT USE pair_live ANY MORE. MAGPAIR is structurally
        //   always live, so |pair_live would be a constant 1 and an all-unwritten string
        //   would certify. The guard must be over the FIELD pairs only.
        assign pair_fieldlive[d][p] = (p == LAGPAIR || p == MAGPAIR) ? 1'b0 :
                                 ((r0 != '0) | (r1 != '0) | (r2 != '0) | (r3 != '0));
      end
      // ⇒ the string certifies if EVERY LIVE pair at this string certifies. A pair with a
      //   null stack (the SPARE, or any unused top) abstains rather than vetoing.
      assign cert[d] = &(pair_cert[d] | ~pair_live[d]) & (|pair_fieldlive[d]);
    end
  endgenerate
  assign any_cert = |cert;
  // per-pair rollup, so the console sees WHICH top disagreed -- a verdict, not a census.
  generate
    for (p = 0; p < NPAIR; p = p + 1) begin : rollup
      logic acc, accl;
      always_comb begin
        acc = 1'b1; accl = 1'b0;
        for (int q = 0; q < NTAP; q++) begin
          accl = accl | pair_live[q][p];
          if (pair_live[q][p]) acc = acc & pair_cert[q][p];
        end
      end
      assign pair_ok[p]   = acc;
      assign pair_used[p] = accl;
    end
  endgenerate

  logic [NTAP-1:0] seen_q;
  always_ff @(posedge clk)
    if (!go || arm_clear) seen_q <= '0;
    else                  seen_q <= seen_q | (cert & due);
  assign seen = seen_q;
  assign any_seen = |seen_q;
endmodule
`default_nettype wire
