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
  // ⛔⛔⛔ FOUR KINDS OF PAIR, NOT ONE. Every bug in this module's verdict has been the
  //   same bug: one cert rule applied to pairs that are different kinds of thing.
  //     FLD1  static scaffold, ZERO DOF        -> any non-zero difference is ILLEGAL
  //     FLD2  the step angle, CONSTANT per loop -> order-0 AND a measured Z[phi] literal
  //     MAG   a signed phi-exponent             -> balance IS zero
  //     FLD3 / LAG / SPARE                      -> SCHEDULES and NULL: they ABSTAIN
  //   A per-instant arm MUST be a FIXED POINT of the advance. MEASURED: only the ZERO and
  //   the CONSTANT are. ⛔ So `dip` cannot live here -- (5,-5,0,0) becomes (0,-5,0,0) after
  //   ONE tick, so a dipole arm certifies for exactly one cycle then vetoes forever. The
  //   dipole is a relation on the RESIDUAL at the taps: rtl/dipole_cert.sv and
  //   arch/rtl/residual_taps.sv. It was never a property of a stack at one instant.
  localparam int FLD1    = 0;
  localparam int FLD2    = 1;
  localparam int FLD3    = 2;
  localparam int MAGPAIR = 3;

  `include "field2_table.vh"
  // ⛔⛔⛔ MEASURED (arch/field2.py, off HIS machine_init.hex): C has 4 loops of 30 and
  //   Re<q,C(q)> is a SINGLE EXACT Z[phi] VALUE PER LOOP -- {(0,-2),(-2,0),(2,-2),(0,0)},
  //   i.e. step angles 72 / 120 / 144 / 180 deg.
  //   ⛔ I WAS CARRYING "144/120/108/90" AND TWO OF THOSE FOUR DO NOT REPRODUCE. 90 and 108
  //     are absent from ALL 7,140 pairwise relations on the carrier, whose whole spectrum is
  //     {72,120,144,180,216,240,288,360}. (144/120/108/90 is the interior-angle run of
  //     decagon/hexagon/pentagon/square, so it may well be a real fact about a DIFFERENT
  //     object. It is NOT the step angle of C. His record is not overwritten here.)
  //   ⇒ FIELD 2'S CONTENT IS A CONSTANT PER LOOP, so its stack is ORDER 0.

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
  // ⚑⚑⚑ THE SPARE IS NOW THE CAUSAL PAIR. CO 080800Z: the tick is the first injection, and
  //   the real nature of the model is a FAN-OUT -- node 0 ticks, its neighbours take their
  //   first tick while node 0 takes its second. We KEEP the synchronous arm and ADD this one.
  //   CO 080815Z: "with my clock family, having a global clock gives every node a global tick
  //   reference regardless of the local holonomy depth." ⇒ depth is a PHASE OFFSET in the
  //   family, NOT an activation delay. I had built a clamp; there is no "not started" state.
  // ⛔⛔ READ-ONLY. MEASURED (arch/causal.py): the per-node depth lag collides on 32 OF 120
  //   nodes at EVERY phase, so it is NOT a bijection. The LAG section below already warned
  //   "per-node lags break the bijection" and this field is exactly that. It is a COMPARISON
  //   arm: read, never advanced into, and it emits NOTHING a carrier could latch.
  localparam int CAUSAL  = SPARE;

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

  // ================= THE ADVANCE -- what makes it a DIFFERENCE STACK ===============
  // ⛔⛔⛔ THIS WAS MISSING, AND WITHOUT IT "difference stack" WAS JUST STORAGE.
  //   CO 072120Z: "a string math quaternion operation is a function of DIFFERENCE, not
  //   static." The stack (W, dW, d2W, d3W) ADVANCES, and the advance IS the computation:
  //        next(x_k) = x_k + x_{k+1}        (the top lane is invariant)
  //   MEASURED: W=n^3, 24 terms, regenerated EXACTLY from four numbers (0,1,6,6); control
  //   fires (perturb d3 -> diverges at term 3). 3 adds per string per pair, no multiplies.
  //
  // ⚑ AND THIS IS THE STATIC/INJECT SPLIT MADE LITERAL: `chain` is what the console
  //   INJECTED (the manipulated copy); `live` is the running difference. `arm_clear` loads
  //   live from chain, then the tick advances it. The static side is never stored -- it is
  //   the formula, which is why the reference arm is free.
  logic [W-1:0] live [0:NPAIR-1][0:NTAP-1][0:LANES-1];
  // ⛔ THE COMMIT MUST BE ONE CYCLE LATE, AND THIS COST ME A FALSE "the injection does
  //   nothing". `chain` shifts on the SAME edge as the commit, so loading live on the push
  //   edge captures the PRE-SHIFT chain -- the value just written is still in flight. A
  //   4-lane write then left live holding the state after 3 writes. Register the push and
  //   load on the FOLLOWING edge, when the chain has settled.
  logic [NPAIR-1:0] push_q;
  always_ff @(posedge clk)
    for (int q = 0; q < NPAIR; q++)
      push_q[q] <= wr_shift && (wr_pair == q[$clog2(NPAIR)-1:0]);
  generate
    for (p = 0; p < NPAIR; p = p + 1) begin : adv
      for (d = 0; d < NTAP; d = d + 1) begin : advs
        always_ff @(posedge clk)
          // ⛔⛔ REAL BUG, CAUGHT BY A VACUOUS-X REPORT: this used to load live <= chain at
          //   !go. But `chain` is CLEARED on that same edge, so live captured the PRE-clear
          //   chain -- X at power-up. Every string above 0 then carried X into the verdict,
          //   and a 4-state checker was the only reason it surfaced as VACUOUS rather than
          //   as a pass. CLEAR live DIRECTLY; do not source it from a register that is also
          //   being cleared.
          if (!go) begin
            for (int k = 0; k < LANES; k++) live[p][d][k] <= '0;
          end else if (arm_clear || push_q[p]) begin
            // ⚑ A CONSOLE WRITE COMMITS IMMEDIATELY. I first required a separate load
            //   event and every testbench broke on it -- "pair 0 is now USED" read 0,
            //   because the verdict reads `live` and nothing had loaded it. A second
            //   commit concept is not in the architecture: writing the inject top IS the
            //   injection. The chain stays as the record of what was written.
            for (int k = 0; k < LANES; k++) live[p][d][k] <= chain[p][d*LANES + k];
          end else if (p != LAGPAIR && p != FLD3 && p != CAUSAL) begin
            // ⛔ the LAG and FIELD 3 do NOT advance: they are SCHEDULES, not difference
            //   stacks. Advancing a schedule makes the read phase drift every tick.
            // ⛔ nor does CAUSAL: its lanes hold the observed node's REAL LIMB PAIR, which is a
            //   STATIC property of that node. Advancing it would walk the Re value off the
            //   nine legal carrier shells and the decode would read `legal`=0 forever.
            for (int k = 0; k < LANES-1; k++) live[p][d][k] <= live[p][d][k] + live[p][d][k+1];
            live[p][d][LANES-1] <= live[p][d][LANES-1];
          end
      end
    end
  endgenerate

  // ================= THE LAG -- the INJECT half of the perm pair ===================
  // ⛔ CO: "lag is a tunable. it is itself supposed to be the 'inject' pairing for the tick
  //   perm top." You do NOT rewire the static top; you shift WHICH PHASE YOU READ.
  //   PER ORBIT (per-node lags break the bijection: 1 collision measured).
  //   Pair index 4 is the lag chain; its first lane per string is that orbit's lag.
  logic [NTAP-1:0] due;
  wire [W-1:0] lag_d_probe = live[LAGPAIR][0][0];   // tb observability only
  generate
    for (d = 0; d < NTAP; d = d + 1) begin : sched
      // ⚑ the schedule is read from `live`, NOT from the chain, so that a planted "let the
      //   schedule advance" fault is OBSERVABLE here. Reading the chain would make the
      //   exclusion untestable by construction -- which is how it went uncaught once.
      wire [W-1:0] lag_d = live[LAGPAIR][d][0];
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
  // ⛔ DECLARED HERE, ABOVE THE ROLLUP THAT READS THEM. They were declared at the
  //   instantiation site further down and three testbenches failed with "identifier 'cz_ok'
  //   is used before its declaration". Verilog is order-sensitive for this; the error was
  //   mine and it was caught by elaboration, not by me.
  logic [2:0] cz_depth;
  logic       cz_legal, cz_is_seed, cz_agrees, cz_ok;
  logic [4:0] cz_sync_ph, cz_ph;
  // the ARM: lane 2 of the causal chain carries (expected depth + 1). Zero means unwritten.
  wire [W-1:0] cz_arm  = live[CAUSAL][0][2];
  wire         cz_armed = (cz_arm != '0);
  wire [2:0]   cz_want  = 3'(cz_arm - 1'b1);

  logic [NPAIR-1:0] pair_cert  [0:NTAP-1];
  logic [NPAIR-1:0] pair_live  [0:NTAP-1];
  logic [NPAIR-1:0] pair_fieldlive [0:NTAP-1];   // the vacuity guard: FIELD pairs only
  generate
    for (d = 0; d < NTAP; d = d + 1) begin : verdict
      for (p = 0; p < NPAIR; p = p + 1) begin : percert
        // ⚑ the verdict reads the LIVE (advancing) stack, not the injected chain. The
        //   chain is what was written; `live` is what the machine is doing with it.
        wire [W-1:0] r0 = live[p][d][0];
        // ⛔⛔⛔ r1, r2, r3 WERE DECLARED HERE AND THE THREE ARMS BELOW READ ONLY THEM, SO AT
        //   LANES=8 LANES 4..7 WERE INVISIBLE TO THE VERDICT -- and all three failed in the
        //   FALSE-PASS direction. MEASURED (arch/sim/tb_lanes8.sv) with a difference planted at
        //   lane 7 and FIELD 1's zero-DOF arm:
        //       pair_cert   read 1, want 0          (certified an illegal difference)
        //       cert[0]     read 1, want 0
        //       fieldlive   read 0, want 1          (the VACUITY GUARD saw "nothing written")
        //   and the window is exactly LANES-4 = 4 ticks, because the advance walks a lane down
        //   one position per tick and the unfixed arms only notice on arrival at lane 3.
        //   ⇒ A console write lands inside that window. A certificate that is wrong for one
        //     tick is wrong.
        //   ⛔ AND THE WHOLE SUITE WAS BLIND TO IT: every other testbench uses LANES=4, where
        //     r0..r3 happens to be all of them. The defect was not merely present, it was
        //     UNREACHABLE. tb_lanes8 exists so that it is reachable.
        // ⇒ LANES-GENERIC REDUCTIONS. all_zero = no lane differs; hi_zero = order 0 (only
        //   lane 0 may be non-zero); any_nz = the string has been written.
        logic all_zero, hi_zero, any_nz;
        always_comb begin
          all_zero = 1'b1;
          hi_zero  = 1'b1;
          any_nz   = 1'b0;
          for (int k = 0; k < LANES; k++)
            if (live[p][d][k] != '0) begin
              all_zero = 1'b0;
              any_nz   = 1'b1;
              if (k > 0) hi_zero = 1'b0;
            end
        end
        // ⛔ the LAG is read from the CHAIN -- it is a schedule the console set, and it
        //   must not be re-read through the advance path.
        wire [W-1:0] c0 = chain[p][d*LANES + 0];
        // ⛔⛔⛔ `lin = ((r1-r0)==r2) && ((r2-r1)==r3)` WAS HERE AND IT WAS WRONG. I shipped
        //   it as "the lineage identity". MEASURED (arch/field2.py): it rejects 12 of 12
        //   ticks of a PROVEN-CORRECT cubic stack, and it rejects every non-zero CONSTANT.
        //   ⇒ THERE IS NO CONSTRAINT AMONG THE FOUR LANES AT ONE INSTANT. Any four numbers
        //     ARE a valid cubic. The identity is TEMPORAL -- next(x_k) = x_k + x_{k+1} --
        //     and it is now IMPLEMENTED above, not checked here.
        //   ⛔ And I am NOT replacing it with a registered previous copy compared against
        //     next==prev[k]+prev[k+1]: that checks my own adder against itself, inside the
        //     box that is the suspect. The advance is verified AT THE BOUNDARY, in sim, by
        //     observing lane 0 over ticks and requiring it to reproduce n^3.

        // FIELD 2's arm: its content is a CONSTANT PER LOOP, and a constant is a FIXED
        // POINT of the advance. So field 2 certifies iff the stack is ORDER 0 and its value
        // is one of the four measured Z[phi] step literals (a-limb; the b-limb rides the
        // next lane up in a 2-limb packing, checked in arch/field2.py).
        // FIELD 1: zero DOF, so the ONLY legal difference is none at all.
        wire f1_static = all_zero;      // LANES-generic: EVERY lane, not just r0..r3

        wire f2_const = hi_zero;        // LANES-generic: order 0 over ALL lanes
        wire f2_lit   = (r0 == W'(F2_A[0])) || (r0 == W'(F2_A[1]))
                     || (r0 == W'(F2_A[2])) || (r0 == W'(F2_A[3]));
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
        assign pair_cert[d][p] = (p == FLD1)    ? f1_static             :
                                 (p == FLD2)    ? (f2_const && f2_lit)   :
                                 // ⚑ MAGPAIR READS LANE 0 ONLY, AND THAT IS DELIBERATE,
                                 //   NOT THE LANES BUG: it carries a signed phi-EXPONENT and
                                 //   balance IS exponent zero. It never read r1..r3 even at
                                 //   LANES=4, so it is not lane-blind -- it is single-lane by
                                 //   construction. Whether a magnitude with high-lane content
                                 //   should still certify is a SEMANTIC question the work order
                                 //   does not raise, so it is NOT changed here.
                                 (p == MAGPAIR) ? (r0 == '0)             :
                                                  1'b1;   // schedules/null: no claim
        // ⚑ LIVE = "this pair makes a claim the verdict must honour". The three LAW pairs
        //   are structurally always live; the three SCHEDULE/NULL pairs never are.
        assign pair_live[d][p] = (p == FLD1 || p == FLD2 || p == MAGPAIR) ? 1'b1 : 1'b0;
        // ⛔ THE VACUITY GUARD CANNOT USE pair_live ANY MORE. MAGPAIR is structurally
        //   always live, so |pair_live would be a constant 1 and an all-unwritten string
        //   would certify. The guard must be over the FIELD pairs only.
        assign pair_fieldlive[d][p] = (p == LAGPAIR || p == MAGPAIR || p == FLD2) ? 1'b0 :
                                 any_nz;    // LANES-generic: ANY lane written, not just r0..r3
      end
      // ⇒ the string certifies if EVERY LIVE pair at this string certifies. A pair with a
      //   null stack (the SPARE, or any unused top) abstains rather than vetoing.
      assign cert[d] = &(pair_cert[d] | ~pair_live[d]);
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
      // ⚑ THE CAUSAL SLOT REPORTS ITS OWN VERDICT HERE. Every other pair rolls up its
      //   per-string cert; the causal pair is a two-sided control on ONE observed node.
      // ⛔⛔⛔ AND IT NEEDS AN EXPLICIT ARM, WHICH I LEARNED FROM MY OWN TESTS FAILING.
      //   I first wrote pair_used[CAUSAL] = cz_legal. tb_reset and tb_stack immediately read
      //   pair_used = 43 instead of 11 and "the SPARE never claims: got 1 want 0". CAUSE: an
      //   UNWRITTEN causal pair holds Re=(0,0), and (0,0) IS a legal carrier shell -- the
      //   belt, depth 3. So "the observed node is on the belt" was indistinguishable from
      //   "nobody wrote an observation." That is the M09 shape, and this file already carries
      //   the rule: "A CONTROL CAN NO LONGER BE AN ABSENCE."
      //   ⇒ LANE 2 IS THE ARM AND IT CARRIES THE CONSOLE'S EXPECTED DEPTH, BIASED BY ONE, so
      //     that zero is never a valid arm. Unwritten => 0 => not armed => ABSTAIN, which
      //     restores the old invariant exactly. Written => the claim is CHECKED, not trusted:
      //     the decode's depth must equal what the console said it would be.
      //   ⚑ The bias-by-one is the same trick as the magnitude pair's phi-lane discriminator:
      //     pick an encoding in which the un-written state cannot spell a legal claim.
      assign pair_ok[p]   = (p == CAUSAL)
                            ? (!cz_armed ? 1'b1
                                         : (cz_ok && cz_legal && (cz_depth == cz_want)))
                            : acc;
      assign pair_used[p] = (p == CAUSAL) ? cz_armed : accl;
    end
  endgenerate

  // ================= THE CAUSAL PAIR ==============================================
  // The observed node's real limb pair arrives on the CAUSAL chain's first two lanes. The
  // console writes it; nothing here advances it. `t` is the SHARED global tick -- that is the
  // whole point: both arms index the same instant, which is what makes them comparable.
  // ⛔⛔ I FIRST ADDED SEVEN OUTPUT PORTS FOR THIS AND IT BROKE tb_stack AND tb_stack2
  //   OUTRIGHT -- both instantiate with `.*`, so a new port is an undeclared signal in the
  //   testbench. That is precisely the "world deconstruction project" the CO ruled out, and
  //   this module's own header claims "ADDING A PAIR IS NPAIR+1. Nothing else changes."
  //   My own extensibility claim failed its own test for the SECOND time in this file.
  //   ⇒ THE VERDICT CHANNEL ALREADY EXISTS: pair_ok[] / pair_used[], one bit per pair. That
  //     is what a per-pair rollup is FOR. Zero new ports. The phase indices stay internal and
  //     the testbench reaches them hierarchically, exactly as lag_d_probe already does.
  causal_pair #(.W(W), .NC(30), .CLK(CLK)) u_causal (
      .clk(clk), .go(go),
      .re_a(live[CAUSAL][0][0]), .re_b(live[CAUSAL][0][1]),
      .t(t),
      .depth(cz_depth), .legal(cz_legal),
      .sync_phase(cz_sync_ph), .causal_phase(cz_ph),
      .is_seed(cz_is_seed), .agrees(cz_agrees), .ctl_ok(cz_ok));

  logic [NTAP-1:0] seen_q;
  always_ff @(posedge clk)
    if (!go || arm_clear) seen_q <= '0;
    else                  seen_q <= seen_q | (cert & due);
  assign seen = seen_q;
  assign any_seen = |seen_q;
endmodule
`default_nettype wire
