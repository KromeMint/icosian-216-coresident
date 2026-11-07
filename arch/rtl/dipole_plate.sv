// dipole_plate.sv -- dipole_cert INSTANTIATED. It never had been.
//
// ⚑ rtl/dipole_cert.sv has existed in the repo the whole time: "with NO reference arm and
//   NO stored copy", negate-and-add, 0 DSP. M15 and M17 both named it as the open build.
//   VERIFIED IN PYTHON FIRST, with controls: 5 of 5 single-limb perturbations rejected,
//   1 of 1 clean accepted. (My first control set was WRONG -- I fed the CORRECT value in
//   as a failure case; the certifier was never at fault.)
// ⚑ (-phi)^n on (1,0) walks (0,-1), (1,1), (-1,-2), (2,3): Fibonacci limbs with alternating
//   sign. THE DIPOLE IS A phi-LADDER STEP, which is why it needs no multiplier.
//
// ⛔ The predecessor is the TICK'S PULL SOURCE -- a wire that already exists. No tap, no
//   phase gate, no address. Compare: the 4-lane string certifier measured 50 LUT/node
//   (5,988 for one plate), which does not scale. This is 2 limbs and no subtraction chain.
`default_nettype none

module dipole_plate #(parameter int W=16, parameter int NSLOT=120) (
    input  var logic clk, run,
    input  var logic [NSLOT*2*W-1:0] seed,     // a port, so nothing constant-folds
    input  var logic                 load,
    output var logic                 any_cert, // a located, self-certified perturbation
    output var logic                 any_active
);
  localparam int unsigned PRED [0:NSLOT-1] = '{
     116,  106,   84,  104,  102,  118,  117,   98,   96,  114,  112,  119,
     110,   73,   71,   86,   85,   65,   63,  105,   60,  100,   99,   82,
      80,  115,   78,  113,  111,   92,   90,  108,  107,   74,   42,   69,
      67,  103,  101,   57,   55,   94,   93,  109,   88,   32,   44,   43,
      30,   28,   72,   70,   24,   22,   68,   66,   40,   38,   83,   61,
      58,   36,   81,   79,   53,   51,   97,   95,   49,   47,   91,   89,
      76,   75,   87,   31,   10,   26,   25,   64,   62,   18,   16,   52,
      50,   77,   45,   12,   11,   29,   27,    8,    6,   41,    4,   39,
      37,   20,   19,   59,   14,   56,   54,   34,   33,   48,   46,    9,
       0,    7,    5,   23,   21,    2,    1,   17,   15,   35,   13,    3
  };
  logic [NSLOT*2*W-1:0] q;
  always_ff @(posedge clk)
    if (load) q <= seed;
    else if (run)
      for (int d = 0; d < NSLOT; d++) q[d*2*W +: 2*W] <= q[PRED[d]*2*W +: 2*W];

  logic [NSLOT-1:0] cert, active;
  genvar n;
  generate
    for (n = 0; n < NSLOT; n = n + 1) begin : dip
      localparam int CB = n*2*W, PB = PRED[n]*2*W;
      dipole_cert #(.W(W)) u (
        .pa(q[PB      +: W]), .pb(q[PB+W    +: W]),
        .ca(q[CB      +: W]), .cb(q[CB+W    +: W]),
        .pv(1'b1), .cv(1'b1), .cert(cert[n]), .active(active[n]));
    end
  endgenerate
  // ⛔ ONE WIRE OUT, not a census. A 120-input popcount is the readout-as-index pattern
  //   that ran two syntheses out of RAM tonight.
  assign any_cert   = |cert;
  assign any_active = |active;
endmodule
`default_nettype wire
