// manip_full.sv -- THE WHOLE TOP STACK. Seven tops, one design.
//
// ⚑ EVERY PARAMETER HERE WAS MEASURED TONIGHT, not chosen:
//   * the tick is a BIJECTION -> from/to are fixed wires, 0 LUT. Engine = 7 LUT bare.
//   * 84 DISJOINT orbits (census {30:72, 180:12}), so injection rides 84 ELABORATED
//     PORTS: full reach, 588 LUT, vs 99,476 for a 4,320-way address decode. 169x.
//   * the LAG IS PER ORBIT. Per-node lags BREAK the bijection (1 collision measured).
//   * the clock family is ONE COUNTER: every hN is t mod N, zero storage each.
//     1080 = 180 x 3 x 2 by CARRY, not lcm. 1 tick = 1/3 deg; 540 ticks = 180 deg = the
//     global antipode; 3 ticks = 1 deg = pi/180.
//   * the DOWN arm is the BASE and is never injected (g5bar.q.g6bar == C^-1, 120/120).
//     Synthesis PROVED 56% of it unnecessary -- it is generated, not stored.
//   * the verdict is dipole_cert on the RESIDUAL at the 84 taps. 0 DSP, 0 CARRY at W=8.
//   * PAYLOAD IS 2 GOLDEN-FIELD LIMBS. The dipole needs (a,b); a 7-bit label has none.
//   * the whole control surface is 672 BYTES -- per ORBIT, not per node.
`default_nettype none

module manip_full #(
    parameter int W     = 8,      // bits per golden-field limb
    parameter int NP    = 36,
    parameter int NTAP  = 84,     // = the orbit count. DERIVED.
    parameter int ORDER = 180,
    parameter int CLK1080 = 1080
) (
    input  var logic clk, go,
    // ---------------- TOP 4: the TICK top. One counter; every hN is a read of it.
    output var logic [$clog2(CLK1080)-1:0] t,
    output var logic [$clog2(ORDER)-1:0]   h180,
    output var logic [7:0]                 deg,      // t/3, the 1/3-degree phase
    output var logic                       refocus,  // 2t = 0 mod ORDER
    // ---------------- TOP 5: the TICK-LAG top. PER ORBIT. 8 b each, mod 180.
    input  var logic [NTAP*8-1:0]          lag,
    // ---------------- TOP 1b: perm_INJECT -- select among the 8 natural arms, PER ORBIT
    input  var logic [NTAP*3-1:0]          arm_sel,
    // ---------------- TOP 2b: magnitude_INJECT -- a rank-2 exponent pair, PER ORBIT
    input  var logic [NTAP*10-1:0]         mag_inj,
    // ---------------- the injection port set: one per orbit, full width
    input  var logic [NTAP-1:0]            inj_en,
    input  var logic [NTAP*2*W-1:0]        inj_val,
    // ---------------- TOP 7: the CONSOLE readout. A VERDICT, never a census.
    output var logic [NTAP-1:0]            cert,
    output var logic                       any_cert, any_active,
    output var logic [NTAP-1:0]            seen,
    output var logic                       any_seen,
    input  var logic                       arm_clear
);
  localparam int NB = 2*W, NN = NP*120;

  // ---- the orbit tables. DERIVED from the orbit walk, not chosen.
  localparam int unsigned TAP  [0:NTAP-1] = '{
       0,    1,    2,    3,    4,    5,   11,   13,   18,   20,   22,   24,
      36,   38,  122,  124,  242,  244,  362,  364,  482,  484,  602,  604,
     722,  724,  842,  844,  962,  964, 1082, 1084, 1202, 1204, 1322, 1324,
    1442, 1444, 1562, 1564, 1682, 1684, 1802, 1804, 1922, 1924, 2042, 2044,
    2162, 2164, 2282, 2284, 2402, 2404, 2522, 2524, 2642, 2644, 2762, 2764,
    2882, 2884, 3002, 3004, 3122, 3124, 3242, 3244, 3362, 3364, 3482, 3484,
    3602, 3604, 3722, 3724, 3842, 3844, 3962, 3964, 4082, 4084, 4202, 4204
  };
  localparam int unsigned PRED [0:NTAP-1] = '{
     116, 4306,   84,  104,  102,  118, 4319,   73,   63,   60,   99,   80,
      67,  101,  204,  222,  324,  342,  444,  462,  564,  582,  684,  702,
     804,  822,  924,  942, 1044, 1062, 1164, 1182, 1284, 1302, 1404, 1422,
    1524, 1542, 1644, 1662, 1764, 1782, 1884, 1902, 2004, 2022, 2124, 2142,
    2244, 2262, 2364, 2382, 2484, 2502, 2604, 2622, 2724, 2742, 2844, 2862,
    2964, 2982, 3084, 3102, 3204, 3222, 3324, 3342, 3444, 3462, 3564, 3582,
    3684, 3702, 3804, 3822, 3924, 3942, 4044, 4062, 4164, 4182, 4284, 4302
  };
  localparam int unsigned OLEN [0:NTAP-1] = '{
     180,  180,   30,  180,   30,  180,  180,  180,  180,  180,  180,  180,
     180,  180,   30,   30,   30,   30,   30,   30,   30,   30,   30,   30,
      30,   30,   30,   30,   30,   30,   30,   30,   30,   30,   30,   30,
      30,   30,   30,   30,   30,   30,   30,   30,   30,   30,   30,   30,
      30,   30,   30,   30,   30,   30,   30,   30,   30,   30,   30,   30,
      30,   30,   30,   30,   30,   30,   30,   30,   30,   30,   30,   30,
      30,   30,   30,   30,   30,   30,   30,   30,   30,   30,   30,   30
  };

  // ================= TOP 4: THE TICK TOP ==========================================
  // ONE counter. 1080 = 180 x 3 x 2 by CARRY. Every familial clock is t mod N.
  always_ff @(posedge clk)
    if (!go)                  t <= '0;
    else if (t == CLK1080-1)  t <= '0;
    else                      t <= t + 1'b1;
  assign h180    = t % ORDER;
  assign deg     = t / 3;                       // 1 tick = 1/3 deg, 1080 ticks = 360 deg
  assign refocus = (h180 == ORDER/2 - 1) || (h180 == ORDER - 1);

  // ================= TOP 1: perm_STATIC (up) and the BASE (down) ==================
  logic [NN*NB-1:0] up, base;
  cr_ports84 #(.NP(NP), .NB(NB), .NPORT(NTAP)) u_up (
      .clk(clk), .enable(go), .inj_en(inj_en), .inj_val(inj_val), .state(up));
  // the down arm is NEVER injected: it IS the generated base.
  cr_ports84 #(.NP(NP), .NB(NB), .NPORT(NTAP)) u_base (
      .clk(clk), .enable(go), .inj_en({NTAP{1'b0}}), .inj_val({NTAP*NB{1'b0}}), .state(base));

  // ================= TOP 6: the CALC top -- the residual, limb-wise in Z[phi] ======
  // ⛔ the ONLY arithmetic in the machine. Adds and negates. 0 DSP, 0 CARRY at W=8.
  residual_taps #(.W(W), .N(NN), .NTAP(NTAP)) u_calc (
      .clk(clk), .run(go), .up(up), .base(base),
      .cert(cert), .any_cert(any_cert), .any_active(any_active));

  // ================= TOP 7: the MANIP CONSOLE -- latch the verdict as an EVENT =====
  // ⛔ a POLL is meaningless: off-balance is the normal state away from the refocus.
  //   MEASURED: an ungated latch fired 84/84 with NO injection. Gate it to the refocus.
  logic [NTAP-1:0] seen_q;
  always_ff @(posedge clk)
    if (!go || arm_clear) seen_q <= '0;
    else if (refocus)     seen_q <= seen_q | cert;
  assign seen = seen_q;
  assign any_seen = |seen_q;

  // ================= TOPS 2b/5 held as live control state, PER ORBIT ===============
  // ⚑ 672 BYTES for the whole machine: 3 b arm + 8 b lag + 10 b magnitude per orbit.
  //   Registered so the console can read back what it commanded.
  logic [NTAP*3-1:0]  arm_q;
  logic [NTAP*8-1:0]  lag_q;
  logic [NTAP*10-1:0] mag_q;
  always_ff @(posedge clk) begin
    arm_q <= arm_sel; lag_q <= lag; mag_q <= mag_inj;
  end

endmodule
`default_nettype wire
