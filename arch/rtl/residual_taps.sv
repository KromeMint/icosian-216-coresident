// residual_taps.sv -- THE VERDICT, WIRED CORRECTLY AT LAST.
//
// ⛔ dipole_cert reads the RESIDUAL, not the field. MEASURED: on an arbitrary seeded field
//   the dipole relation holds at 0 of 119 adjacent pairs, so feeding it `up_state` made it
//   report 84/84 off balance with AND without an injection -- the negative control failed.
//
// ⚑ AND THE DOWN ARM NEED NOT BE STORED. It is never injected, so it IS the base field,
//   and the base is GENERATED (|<g5,g6>| = 120 == machine_init.hex, any vertex in <=9
//   multiplies). residual[n] = up[n] - base(n) limb-wise in Z[phi]. One state, not two.
//
// ⚑ PAYLOAD IS TWO LIMBS. The dipole relates two golden-field pairs (a + b.phi), so a
//   7-bit LABEL cannot feed it -- there is no (a,b) to test. Independent of the
//   "a label needs a table" argument, same conclusion.
`default_nettype none

module residual_taps #(parameter int W=8, parameter int N=4320, parameter int NTAP=84) (
    input  var logic clk, run,
    // the UP arm's two limbs per node. The ONLY stored state.
    input  var logic [N*2*W-1:0] up,
    // the generated base, same shape -- a FUNCTION of (node, tick), not a register.
    input  var logic [N*2*W-1:0] base,
    output var logic [NTAP-1:0]  cert,
    output var logic             any_cert, any_active
);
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
  logic [NTAP-1:0] active;
  genvar n;
  generate
    for (n = 0; n < NTAP; n = n + 1) begin : res
      localparam int CB = TAP[n]*2*W, PB = PRED[n]*2*W;
      // the residual at the tap and at its predecessor -- limb-wise subtraction, the
      // only arithmetic in the whole verdict.
      wire signed [W-1:0] ca = up[CB      +: W] - base[CB      +: W];
      wire signed [W-1:0] cb = up[CB+W    +: W] - base[CB+W    +: W];
      wire signed [W-1:0] pa = up[PB      +: W] - base[PB      +: W];
      wire signed [W-1:0] pb = up[PB+W    +: W] - base[PB+W    +: W];
      dipole_cert #(.W(W)) u (.pa(pa), .pb(pb), .ca(ca), .cb(cb),
                              .pv(1'b1), .cv(1'b1), .cert(cert[n]), .active(active[n]));
    end
  endgenerate
  assign any_cert = |cert;  assign any_active = |active;
endmodule
`default_nettype wire
