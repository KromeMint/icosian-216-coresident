// string_cert.sv -- THE VERDICT IS A LOCAL STRING-QUATERNION IDENTITY.
//
// ⛔⛔ WHY THE TAP/ARM VERDICT FAILED, measured in sim:
//   * `balance` (up arm vs down arm at a tap) is FALSE at 178 of 180 phases with NO
//     injection -- the arms run in opposite directions and agree only when 2t = 0 mod
//     ORDER. OFF-BALANCE IS THE NORMAL STATE.
//   * gating to the refocus made the negative control pass, but then a real injection
//     latched 0 of 84 orbits: the residual sits on exactly ONE of 4,320 nodes and the
//     verdict watches 84. It is BLIND unless the datum happens to be at a tap.
//
// ⚑ THE STRING QUATERNION IS A *LOCAL* CHECK AND NEEDS NO TAP AND NO PHASE.
//   plate1/transform.py::registration:  q_n = W_n + dW_n i + d2W_n j + d3W_n k
//   plate1/transform.py::lineage_ok  :  dW[n+1] - dW[n] == d2W[n]
//                                       d2W[n+1] - d2W[n] == d3W[n]
//   Both operands are a node and its TICK-SUCCESSOR -- already wired together by the
//   permutation. ZERO extra routing, and it fires AT the corrupted node.
//   MEASURED in python with controls: flip lane x/y/z -> lineage fires (2/3/1 hits);
//   flip lane w -> lineage silent, caught instead by w vs integrate(dW). TWO witnesses.
`default_nettype none

module string_cert1 #(
    parameter int NP = 1,
    parameter int LW = 8,              // bits per lane
    parameter int NPORT = 4
) (
    input  var logic clk, run, load,
    input  var logic [NP*120*4*LW-1:0] seed_q,
    input  var logic [NPORT-1:0]      inj_en,
    input  var logic [NPORT*4*LW-1:0] inj_q,      // a full string quaternion per port
    // ⛔ NO PER-NODE BUS OUT AND NO COUNT. A 4,320-bit output and a 4,320-input
    //   popcount are both a CENSUS -- the readout-as-index pattern that cost 49,930 LUT
    //   on the 216. The verdict is ONE WIRE: does the string hold anywhere it is checked.
    output var logic                  all_ok
);
  localparam int N = NP*120, QW = 4*LW;
  localparam int unsigned SUCC [0:N-1] = '{
     108,  114,  113,  119,   94,  110,   92,  109,   91,  107,   76,   88,
      87,  118,  100,  116,   82,  115,   81,   98,   97,  112,   53,  111,
      52,   78,   77,   90,   49,   89,   48,   75,   45,  104,  103,  117,
      61,   96,   57,   95,   56,   93,   34,   47,   46,   86,  106,   69,
     105,   68,   84,   65,   83,   64,  102,   40,  101,   39,   60,   99,
      20,   59,   80,   18,   79,   17,   55,   36,   54,   35,   51,   14,
      50,   13,   33,   73,   72,   85,   26,   63,   24,   62,   23,   58,
       2,   16,   15,   74,   44,   71,   30,   70,   29,   42,   41,   67,
       8,   66,    7,   22,   21,   38,    4,   37,    3,   19,    1,   32,
      31,   43,   12,   28,   10,   27,    9,   25,    0,    6,    5,   11
  };
  localparam int unsigned PSRC [0:N-1] = '{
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
  localparam int unsigned PORTN [0:NPORT-1] = '{
    0, 1, 2, 3
  };

  logic [N*QW-1:0] q;
  logic [N-1:0] lineage_ok;
  logic seeded = 1'b0;
  integer si;

  // the tick: a pull map on whole quaternions. Still wires.
  logic [N*QW-1:0] nxt;
  always_comb for (int d = 0; d < N; d++) nxt[d*QW +: QW] = q[PSRC[d]*QW +: QW];

  // ⛔ BUG FOUND: I had `always_comb ov = nxt;` AND a generate of 84 MORE always_comb
  //   blocks all driving `ov`. MULTIPLE always_comb DRIVERS ON ONE VARIABLE is illegal
  //   and the design synthesised to LUT=0 FF=0 -- entirely deleted. ONE block now, with
  //   the 84 elaborated injections inline, where last-write-wins is well defined.
  //   That is the M09 lesson again: order inside one always_comb IS the semantics.
  // ⛔ the flat 138,240-bit `ov` with 84 overrides hit 420,118 pins on ONE instance
  //   (Synth 8-5402) and the synthesis ran the box out of RAM at 0.4 GB. The override
  //   belongs INSIDE each node's own always_ff, where it is a 2:1 mux on that node only
  //   -- which is what measured 7 LUT/port on the arm. Not a machine-wide vector op.
  logic [N*QW-1:0] ov;
  always_comb begin
    ov = nxt;
    if (inj_en[0]) ov[0*QW +: QW] = inj_q[0*QW +: QW];
    if (inj_en[1]) ov[1*QW +: QW] = inj_q[1*QW +: QW];
    if (inj_en[2]) ov[2*QW +: QW] = inj_q[2*QW +: QW];
    if (inj_en[3]) ov[3*QW +: QW] = inj_q[3*QW +: QW];
  end

  // ⛔ a CONSTANT seed lets the tool prove the machine constant -- it bit me twice
  //   tonight (FF 210 of 30,240, then LUT=0 here). The seed is a PORT.
  always_ff @(posedge clk)
    if (load) q <= seed_q;
    else if (!seeded) begin
      // a VALID string: W = si, so dW = 1, d2W = 0, d3W = 0 -- lineage holds by
      // construction, which is what makes a break detectable.
      for (si = 0; si < N; si = si + 1) begin
        q[(si*QW)        +: LW] <= si[LW-1:0];
        q[(si*QW)+LW     +: LW] <= {{(LW-1){1'b0}}, 1'b1};
        q[(si*QW)+2*LW   +: LW] <= '0;
        q[(si*QW)+3*LW   +: LW] <= '0;
      end
      seeded <= 1'b1;
    end else if (run) q <= ov;

  // ---------------------------------------------------------------- THE VERDICT
  // per node, against its TICK-SUCCESSOR. Local, always valid, no phase.
  genvar n;
  generate
    for (n = 0; n < N; n = n + 1) begin : cert
      localparam int A0 = n*QW, B0 = SUCC[n]*QW;
      wire signed [LW-1:0] a_d1 = q[A0+LW   +: LW], b_d1 = q[B0+LW   +: LW];
      wire signed [LW-1:0] a_d2 = q[A0+2*LW +: LW], b_d2 = q[B0+2*LW +: LW];
      wire signed [LW-1:0] a_d3 = q[A0+3*LW +: LW];
      assign lineage_ok[n] = ((b_d1 - a_d1) == a_d2) && ((b_d2 - a_d2) == a_d3);
    end
  endgenerate
  // reduce as a TREE inside the generate, never as a wide output bus
  assign all_ok = &lineage_ok;
endmodule
`default_nettype wire
