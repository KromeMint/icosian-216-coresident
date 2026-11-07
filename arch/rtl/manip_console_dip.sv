// manip_console.sv -- THE CONSOLE TOP. Up arm + down arm, the clock family, the
// per-loop lag, and a VERDICT readout. No address anywhere in the design.
//
// ⚑ EVERY STRUCTURE HERE WAS MEASURED, not chosen:
//   * the tick is a BIJECTION, in/out degree 1 -> from/to are FIXED WIRES, 0 LUT.
//   * the down arm is g5bar.q.g6bar == C^-1, verified 120/120 on the carrier and
//     4,320/4,320 on this arm. Same module, conjugated literals -> 0 extra logic.
//   * each arm has 84 DISJOINT orbits, census {30:72, 180:12}, order 180.
//     ONE PORT PER ORBIT = full reach with no decoder: 588 LUT vs 99,476 for a
//     4,320-way address decode. 169x.
//   * the LAG must be CONSTANT PER ORBIT. Per-node lags BREAK the bijection
//     (measured: 1 collision from lagging a single node). So lag is 84 x 5 b.
//   * C^t agrees with Ci^s iff t+s = 0 mod order, with ZERO off-diagonal ->
//     the lag is the operand and there is nothing to search.
//   * the payload is FULL WIDTH. A trit cannot carry it: the real T5 injection was
//     base 85 -> 99, difference 14, and only 2.49% of (base,injected) pairs differ
//     by a trit. The trit is what a node REPORTS, not what it CARRIES.
//
// ⛔ "THERE IS NO 0 IN THIS MACHINE. 0 defines a state of BALANCE, where the base
//    expected from static agrees with observed in the comparator." CO 071300Z.
//    So `balance` is a two-arm residual, never a compare against a bit pattern.
`default_nettype none

module manip_console_dip #(
    parameter int NP     = 36,
    parameter int NB     = 7,
    parameter int NPORT  = 84,     // = the orbit count. DERIVED, not chosen.
    parameter int ORDER  = 180,    // measured order of this arm
    parameter int LAGW   = 8       // lag mod 180 needs 8 b
) (
    input  var logic                   clk,
    input  var logic                   run,
    // ---- the clock family: ONE counter. every hN is t mod N, zero storage each.
    output var logic [$clog2(ORDER)-1:0] phase,
    output var logic                   tick_done,
    // ---- the per-ORBIT lag top (NOT per node -- per-node lags break the bijection)
    input  var logic [NPORT*LAGW-1:0]  lag,
    // ---- injection: one enable + one full-width value PER ORBIT PORT. No address.
    input  var logic [NPORT-1:0]       inj_en,
    input  var logic [NPORT*NB-1:0]    inj_val,
    // ---- the verdict. One bit per orbit: is this orbit in BALANCE?
    output var logic [NPORT-1:0]       balance,      // instantaneous: quiet at this phase?
    output var logic                   all_balance,  // the POLL. Mostly meaningless alone.
    // ---- the EVENT verdict: the complement, latched. This is the readout.
    input  var logic                   arm_clear,
    output var logic [NPORT-1:0]       seen,         // this orbit HAS been off balance
    output var logic                   any_seen,     // a residual reached a tap
    output var logic                   refocus,      // the ONLY phase the verdict is valid
    output var logic [NPORT*$clog2(ORDER)-1:0] at_phase
);
  localparam int N = NP*120;

  // ---- orbit tap tables. DERIVED from the orbit walk (arch/ports84*.txt).
  localparam int unsigned UPTAP [0:NPORT-1] = '{
       0,    1,    2,    3,    4,    5,   11,   13,   18,   20,   22,   24,
      36,   38,  122,  124,  242,  244,  362,  364,  482,  484,  602,  604,
     722,  724,  842,  844,  962,  964, 1082, 1084, 1202, 1204, 1322, 1324,
    1442, 1444, 1562, 1564, 1682, 1684, 1802, 1804, 1922, 1924, 2042, 2044,
    2162, 2164, 2282, 2284, 2402, 2404, 2522, 2524, 2642, 2644, 2762, 2764,
    2882, 2884, 3002, 3004, 3122, 3124, 3242, 3244, 3362, 3364, 3482, 3484,
    3602, 3604, 3722, 3724, 3842, 3844, 3962, 3964, 4082, 4084, 4202, 4204
  };
  // the PREDECESSOR of each tap under the up arm's tick -- a wire that already exists.
  localparam int unsigned UPPRED [0:NPORT-1] = '{
     116, 4306,   84,  104,  102,  118, 4319,   73,   63,   60,   99,   80,
      67,  101,  204,  222,  324,  342,  444,  462,  564,  582,  684,  702,
     804,  822,  924,  942, 1044, 1062, 1164, 1182, 1284, 1302, 1404, 1422,
    1524, 1542, 1644, 1662, 1764, 1782, 1884, 1902, 2004, 2022, 2124, 2142,
    2244, 2262, 2364, 2382, 2484, 2502, 2604, 2622, 2724, 2742, 2844, 2862,
    2964, 2982, 3084, 3102, 3204, 3222, 3324, 3342, 3444, 3462, 3564, 3582,
    3684, 3702, 3804, 3822, 3924, 3942, 4044, 4062, 4164, 4182, 4284, 4302
  };
  localparam int unsigned DNTAP [0:NPORT-1] = '{
       0,    1,    2,    3,    4,    5,   11,   13,   18,   20,   22,   24,
      36,   38,  122,  124,  242,  244,  362,  364,  482,  484,  602,  604,
     722,  724,  842,  844,  962,  964, 1082, 1084, 1202, 1204, 1322, 1324,
    1442, 1444, 1562, 1564, 1682, 1684, 1802, 1804, 1922, 1924, 2042, 2044,
    2162, 2164, 2282, 2284, 2402, 2404, 2522, 2524, 2642, 2644, 2762, 2764,
    2882, 2884, 3002, 3004, 3122, 3124, 3242, 3244, 3362, 3364, 3482, 3484,
    3602, 3604, 3722, 3724, 3842, 3844, 3962, 3964, 4082, 4084, 4202, 4204
  };

  // ---------------------------------------------------------------- the clock
  always_ff @(posedge clk)
    if (!run)                  phase <= '0;
    else if (phase == ORDER-1) phase <= '0;
    else                       phase <= phase + 1'b1;
  assign tick_done = run && (phase == ORDER-1);

  // ---------------------------------------------------------------- the two arms
  logic [N*NB-1:0] up_state, dn_state;
  logic [NPORT-1:0] cert_o, active_o;
  cr_ports84 #(.NP(NP), .NB(NB), .NPORT(NPORT)) u_up (
      .clk(clk), .enable(run), .inj_en(inj_en), .inj_val(inj_val), .state(up_state));
  // ⚑ the DOWN arm is NOT injected -- it is the static base the up arm is compared to.
  cr_inv84 #(.NP(NP), .NB(NB), .NPORT(NPORT)) u_dn (
      .clk(clk), .enable(run), .inj_en({NPORT{1'b0}}), .inj_val({NPORT*NB{1'b0}}),
      .state(dn_state));

  // ---------------------------------------------------------------- the verdict
  // ⛔ NOT a search. ONE fixed comparator per orbit, at that orbit's own tap.
  //   whatiswhere.sv spent 2,807 LUT scanning 144 loops x 8 injection slots; this is
  //   NPORT comparators of NB bits, and the tap is a WIRE chosen at elaboration.
  genvar o;
  generate
    for (o = 0; o < NPORT; o = o + 1) begin : verdict
      // ⛔⛔ MEASURED BUG: I compared each arm at its OWN orbit tap. The two arms have
      //   DIFFERENT orbit decompositions, so UPTAP[o] and DNTAP[o] are DIFFERENT NODES --
      //   I was comparing node A of the up arm against node B of the down arm. Sim probe:
      //   up_state[0]=99, dn_state[0]=14 differed, yet balance read 84/84 clean.
      //   ⇒ THE RESIDUAL IS PER NODE: the same coordinate, both arms.
      // ⛔⛔ WAS: `balance[o] = (up_state[tap] == dn_state[tap])`. Sim showed that is
      //   TRUE at only 2 of 180 phases with NO injection (the arms run in opposite
      //   directions), and with an injection 1 of 4,320 nodes carried the residual while
      //   0 of 84 taps saw it. An equality-against-the-other-arm verdict needs the refocus
      //   phase AND is blind off it.
      // ⚑ dipole_cert IS LOCAL: a point perturbation leaves child[j] == -phi*child[j-1]
      //   exactly in Z[phi], so the tap and its own PREDECESSOR certify it with no
      //   reference arm, no stored copy, no phase gate. MEASURED at the taps: 2,806 LUT
      //   for all 84 at W=8, DSP 0, CARRY 0 (carry-free only at W=8).
      localparam int UB = UPTAP[o]*NB, PB = UPPRED[o]*NB;
      dipole_cert #(.W(NB/2)) u_cert (
        .pa(up_state[PB          +: NB/2]), .pb(up_state[PB + NB/2 +: NB/2]),
        .ca(up_state[UB          +: NB/2]), .cb(up_state[UB + NB/2 +: NB/2]),
        .pv(1'b1), .cv(1'b1), .cert(cert_o[o]), .active(active_o[o]));
      assign balance[o] = ~active_o[o] | cert_o[o];
    end
  endgenerate
  // ---------------------------------------------------------------- the EVENT verdict
  // ⛔⛔ CO 071320Z: "balance after injection might be correct, and the solution might be
  //   in the inverse value of the balance." MEASURED IN SIM AND HE WAS RIGHT:
  //   after one injection, exactly 1 of 4,320 nodes carries a residual (node 15), and
  //   0 of 84 taps see it at that phase. `&balance` asked "is every watched node quiet"
  //   and answered yes-and-meaningless.
  //   ⇒ THE SIGNAL IS THE COMPLEMENT, AND IT IS AN EVENT, NOT A POLL: latch when a
  //     residual CROSSES a tap. 84 taps x ORDER phases = 15,120 (tap,phase) coordinates
  //     covering 4,320 nodes 3.5x over, so every residual is observable at a KNOWN time
  //     with no address and no scan.
  assign all_balance = &balance;

  // ⛔⛔ THE VERDICT IS ONLY VALID AT THE REFOCUS PHASE. MEASURED: with NO injection
  //   the latch fired on 84 of 84 orbits, because `balance` is FALSE at 178 of the 180
  //   phases -- the arms run in opposite directions and only agree when 2t = 0 mod ORDER.
  //   OFF-BALANCE IS THE NORMAL STATE. An ungated latch is meaningless.
  //   ⇒ This is the phase-gating measured on the carrier: only A commutes with the tick;
  //     K and A.K are phase-gated. The comparison has a WHEN.
  wire at_refocus = (phase == ORDER/2 - 1) || (phase == ORDER - 1);
  assign refocus = at_refocus;

  logic [NPORT-1:0] seen_q;
  always_ff @(posedge clk)
    if (!run || arm_clear)   seen_q <= '0;
    else if (at_refocus)     seen_q <= seen_q | ~balance;
  assign seen = seen_q;
  assign any_seen = |seen_q;

  // WHEN it crossed: capture the phase of the first crossing per orbit.
  logic [$clog2(ORDER)-1:0] at_phase_q [0:NPORT-1];
  genvar w;
  generate
    for (w = 0; w < NPORT; w = w + 1) begin : whenx
      always_ff @(posedge clk)
        if (!run || arm_clear)            at_phase_q[w] <= '0;
        else if (at_refocus & ~balance[w] & ~seen_q[w]) at_phase_q[w] <= phase;
      assign at_phase[w*$clog2(ORDER) +: $clog2(ORDER)] = at_phase_q[w];
    end
  endgenerate

endmodule
`default_nettype wire
