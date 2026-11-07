// GENERATED from the PROVEN chain: ring216_sp3_top + ONE extra seam-port pair, + INJECTION.
// Staged 120:1 readout preserved verbatim -- it is what keeps the 181,440 FF alive.
//   EN3 : SEAM3 wired as a 36-RING over g = ce + 6*bk   (organization A)
//   EN4 : SEAM4 wired as a 6-RING over bk               (organization B outer)
// SEAM1 (plate) and SEAM2 (cell) are internal to cell6_inj / ring36_inj and always live.
// SEAM4 slots are WHOLE RIGHT-H6 FIBERS: required for P.R~ = R~.P (2,160 -> 0).
//
// INJECTION: 6 injectable cells on the DIAGONAL (block b -> its cell b). MEASURED: 6 cells
// reach 612/612 orbits and all 25,920 nodes; 1 cell reaches 198/612. One-hot constant-index
// post-tick override: +3,257 LUT/cell vs +10,351 and 2 CARRY8 for a variable part-select.
//
// ⛔⛔⛔ THE TICK SEQUENCER IS IN FABRIC, AND IT HAS TO BE. Jip caught this 061520Z:
//   a VIO commit takes MILLISECONDS -- ~5,000,000 cycles at 100 MHz. So NOTHING asserted from
//   the host can last one cycle. Holding the raw inj probe high re-forces the target node every
//   cycle, and the injected label never leaves as a POINT perturbation -- a copy departs on
//   every tick and smears inj_val along the whole orbit segment. Meanwhile the oracle
//   (analysis/check_silicon.py --inject) predicts exactly ONE overridden node. Console and
//   oracle disagreed, and I would have read the difference as a hardware fault.
//   ⇒ run_go / inj_arm are LEVELS from the VIO. This module edge-detects them and runs
//     EXACTLY run_n ticks, with the override on tick 1 ONLY. Same one-shot pattern as
//     sieve72_core.sv's reset-independent power-up and perm_inject_arm.sv's `load`.
//   ⇒ ticks_done is READ BACK so the host MEASURES how many ticks executed instead of
//     assuming. A sequencer whose count cannot be checked is an assumption, not an instrument.
//
// THE ORACLE CONTRACT, stated here so the two cannot drift:
//   after a run of N ticks with inj_arm high:
//     background state = P^N (seed)
//     injected label   = at node P^(N-1) (x0),  x0 = the injected node
//   because the override lands POST-TICK on tick 1, then rides N-1 further ticks.
`default_nettype none
module ring216_down #(parameter int NB=7, parameter bit EN3=1, parameter bit EN4=1, parameter int DIR=1) (
    input  var logic clk,
    // ---- tick sequencer (levels from the VIO; edges detected here)
    input  var logic run_go,                 // rising edge starts a run of run_n ticks
    input  var logic [15:0] run_n,
    input  var logic inj_arm,                // sampled at run start; tick 1 carries the override
    // ---- injection site
    input  var logic [2:0] inj_blk, input var logic [2:0] inj_plate,
    input  var logic [6:0] inj_slot, input var logic [NB-1:0] inj_val,
    // ---- addressed readout
    input  var logic [2:0] sel_blk, input var logic [2:0] sel_cell,
    input  var logic [2:0] rd_plate, input var logic [6:0] rd_slot,
    output var logic [NB-1:0] rd_q,
    // ---- sequencer status, read back so the tick count is MEASURED
    output var logic [15:0] ticks_done,
    output var logic busy);

  localparam int NB3=6, CW=504, BW=3024;

  // ---- ONE-SHOT SEQUENCER ------------------------------------------------------------
  logic go_q;
  always_ff @(posedge clk) go_q <= run_go;
  wire go_pulse = run_go & ~go_q;

  logic [15:0] cnt;
  logic armed;
  always_ff @(posedge clk) begin
    if (go_pulse) begin
      cnt        <= run_n;
      ticks_done <= 16'd0;
      armed      <= inj_arm;
    end else if (cnt != 16'd0) begin
      cnt        <= cnt - 16'd1;
      ticks_done <= ticks_done + 16'd1;
      armed      <= 1'b0;            // exactly ONE cycle of override, on tick 1
    end
  end
  wire tick_en  = (cnt != 16'd0);
  wire inj_fire = tick_en & armed;
  assign busy = tick_en;

  // ---- THE ENGINE --------------------------------------------------------------------
  logic [BW-1:0] s3o [0:NB3-1], s3i [0:NB3-1];
  logic [BW-1:0] s4o [0:NB3-1], s4i [0:NB3-1];
  logic [NB-1:0] bq [0:NB3-1];
  genvar b;
  generate for (b=0;b<NB3;b++) begin: u_blk
    ring36_down #(.NB(NB), .BID(b), .INJ_CELL(b), .DIR(DIR)) u (
      .clk(clk), .enable(tick_en),
      .inj_fire(inj_fire && (inj_blk==b[2:0])),
      .inj_plate(inj_plate), .inj_slot(inj_slot), .inj_val(inj_val),
      .s3_in(s3i[b]), .s3_out(s3o[b]),
      .s4_in(s4i[b]), .s4_out(s4o[b]),
      .sel_cell(sel_cell), .rd_plate(rd_plate), .rd_slot(rd_slot), .rd_q(bq[b]));
  end endgenerate
  // SEAM3: 36-ring. cell k receives from cell k-1 across the whole 36, carrying between blocks.
  genvar k;
  generate for (k=0;k<36;k++) begin: r36
    localparam int SRC = (k+36+DIR)%36;
    assign s3i[k/6][(k%6)*CW +: CW] = EN3 ? s3o[SRC/6][(SRC%6)*CW +: CW]
                                          : s3o[k/6][(k%6)*CW +: CW];
  end endgenerate
  // SEAM4: 6-ring over blocks.
  generate for (b=0;b<NB3;b++) begin: r6
    assign s4i[b] = EN4 ? s4o[(b+NB3+DIR)%NB3] : s4o[b];
  end endgenerate
  logic [NB-1:0] q1; integer j;
  always_comb begin q1='0; for(j=0;j<NB3;j=j+1) if (sel_blk==j[2:0]) q1=bq[j]; end
  logic [NB-1:0] q2; always_ff @(posedge clk) q2<=q1; assign rd_q=q2;
endmodule
`default_nettype wire
