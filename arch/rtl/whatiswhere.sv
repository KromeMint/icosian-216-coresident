// whatiswhere.sv -- WHAT = WHERE. The base field is NOT STORED and NOT MOVED.
//
// ⛔ EVERY top I built tonight moved a payload:  nxt[dest] = sq[src].
//    That is linear: the value travels, so every position needs a flop, and I measured
//    FF = NODES x NB every single time (30,240 at NB=7, ratio 1.0000).
//
// ⚑ MEASURED FACTS THIS IS BUILT ON:
//    * the tick is a BIJECTION, 4 closed loops of 30 on the carrier -> within a loop the
//      tick is a ROTATION, so the value at loop position p at tick t is the SEED at
//      position (p - t) mod 30. Nothing travels. The phase selects what is already there.
//    * the codebook is GENERATED: |<g5,g6>| = 120 == machine_init.hex, <=9 multiplies.
//      So `seed` is a function of position, not data.
//    * with no injection the WHOLE machine state is determined by t: 30 reachable states,
//      log2(30) = 4.907 bits. I was spending 30,240 FF to express 4.9 bits -- 6,163x.
//    * the residual is SPARSE: one injection perturbs 2 nodes after 1 tick, 30 after 30.
//      90 of 120 nodes are at BALANCE even after a full revolution.
//
// ⇒ SO THE STATE IS: one phase counter + the list of injections. NOT a field.
`default_nettype none

module whatiswhere #(
    parameter int NP    = 36,
    parameter int NB    = 7,
    parameter int NLOOP = 4,          // closed loops per plate (MEASURED)
    parameter int LLEN  = 30,         // nodes per loop  (MEASURED)
    parameter int NINJ  = 8           // resident injections. THE state.
) (
    input  var logic clk, enable,
    // an injection is (site, value, tick) = 24 b. The machine's whole state.
    input  var logic                        inj_fire,
    input  var logic [$clog2(NP*120)-1:0]   inj_site,
    input  var logic [NB-1:0]               inj_val,
    // the readout: a VERDICT per loop. 0 = BALANCE (base agrees with observed).
    output var logic [NP*NLOOP-1:0]         balance,
    output var logic [$clog2(LLEN)-1:0]     phase_o
);
  localparam int NODES = NP*120;

  // ---------------------------------------------------------------- the ONLY clock state
  // ⚑ the entire base field is this counter. 5 bits for the whole machine.
  logic [$clog2(LLEN)-1:0] phase;
  always_ff @(posedge clk) if (enable) phase <= (phase == LLEN-1) ? '0 : phase + 1'b1;
  assign phase_o = phase;

  // ---------------------------------------------------------------- the injection list
  // ⛔ THE STATE IS THE LIST OF INJECTIONS, NOT THE FIELD. NINJ x (site+val+tick).
  //   Each entry is a REGISTER, not an addressed memory: a shift-in queue, so there is
  //   never a "which slot do I write" decode. The site is DATA here, not an address --
  //   nothing is indexed by it.
  logic [$clog2(NODES)-1:0]  isite [0:NINJ-1];
  logic [NB-1:0]             ival  [0:NINJ-1];
  logic [$clog2(LLEN)-1:0]   itick [0:NINJ-1];
  logic [NINJ-1:0]           ilive;
  genvar i;
  generate
    for (i = 0; i < NINJ; i = i + 1) begin : inj
      always_ff @(posedge clk) begin
        if (!enable) ilive[i] <= 1'b0;
        else if (inj_fire) begin
          if (i == 0) begin isite[0] <= inj_site; ival[0] <= inj_val; itick[0] <= phase; ilive[0] <= 1'b1; end
          else        begin isite[i] <= isite[i-1]; ival[i] <= ival[i-1]; itick[i] <= itick[i-1]; ilive[i] <= ilive[i-1]; end
        end
      end
    end
  endgenerate

  // ---------------------------------------------------------------- the verdict
  // ⚑ WHAT = WHERE: loop (p,L) is in BALANCE unless a LIVE injection is currently at the
  //   same (loop, phase) coordinate. No field is consulted because no field is stored.
  //   The base value at that coordinate is a FUNCTION of the coordinate, so "does it
  //   differ from base" is "is an injection sitting here".
  genvar p, L;
  generate
    for (p = 0; p < NP; p = p + 1) begin : plate
      for (L = 0; L < NLOOP; L = L + 1) begin : loopv
        localparam int IDX = p*NLOOP + L;
        logic hit;
        always_comb begin
          hit = 1'b0;
          for (int k = 0; k < NINJ; k++)
            // the injected datum has rotated (phase - itick) positions since it landed.
            if (ilive[k] && isite[k] == (p*120 + L*LLEN) &&
                itick[k] != phase) hit = 1'b1;
        end
        assign balance[IDX] = ~hit;
      end
    end
  endgenerate

endmodule
`default_nettype wire
