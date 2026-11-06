// GENERATED from the PROVEN chain: ring216_sp3_top + ONE extra seam-port pair.
// Staged 120:1 readout preserved verbatim -- it is what keeps the 181,440 FF alive.
//   EN3 : SEAM3 wired as a 36-RING over g = ce + 6*bk   (organization A)
//   EN4 : SEAM4 wired as a 6-RING over bk               (organization B outer)
// SEAM1 (plate) and SEAM2 (cell) are internal to cell6_4 / ring36_4 and always live.
// SEAM4 slots are WHOLE RIGHT-H6 FIBERS: required for P.R~ = R~.P (2,160 -> 0).
module ring216_inj #(parameter int NB=7, parameter bit EN3=1, parameter bit EN4=1) (
    input  logic clk, input logic enable,
    // INJECTION: 6 injectable cells on the DIAGONAL (block b -> its cell b).
    // MEASURED: 6 cells reach 612/612 orbits and all 25,920 nodes. 1 cell reaches 198/612.
    input  logic inj_en, input logic [2:0] inj_blk,
    input  logic [2:0] inj_plate, input logic [6:0] inj_slot,
    input  logic [NB-1:0] inj_val,
    input  logic [2:0] sel_blk, input logic [2:0] sel_cell,
    input  logic [2:0] rd_plate, input logic [6:0] rd_slot,
    output logic [NB-1:0] rd_q);
  localparam int NB3=6, CW=504, BW=3024;
  logic [BW-1:0] s3o [0:NB3-1], s3i [0:NB3-1];
  logic [BW-1:0] s4o [0:NB3-1], s4i [0:NB3-1];
  logic [NB-1:0] bq [0:NB3-1];
  genvar b;
  generate for (b=0;b<NB3;b++) begin: u_blk
    ring36_inj #(.NB(NB), .BID(b), .INJ_CELL(b)) u (
      .clk(clk), .enable(enable),
      .inj_en(inj_en && (inj_blk==b[2:0])),
      .inj_plate(inj_plate), .inj_slot(inj_slot), .inj_val(inj_val),
      .s3_in(s3i[b]), .s3_out(s3o[b]),
      .s4_in(s4i[b]), .s4_out(s4o[b]),
      .sel_cell(sel_cell), .rd_plate(rd_plate), .rd_slot(rd_slot), .rd_q(bq[b]));
  end endgenerate
  // SEAM3: 36-ring. cell k receives from cell k-1 across the whole 36, carrying between blocks.
  genvar k;
  generate for (k=0;k<36;k++) begin: r36
    localparam int SRC = (k+36-1)%36;
    assign s3i[k/6][(k%6)*CW +: CW] = EN3 ? s3o[SRC/6][(SRC%6)*CW +: CW]
                                          : s3o[k/6][(k%6)*CW +: CW];
  end endgenerate
  // SEAM4: 6-ring over blocks.
  generate for (b=0;b<NB3;b++) begin: r6
    assign s4i[b] = EN4 ? s4o[(b+NB3-1)%NB3] : s4o[b];
  end endgenerate
  logic [NB-1:0] q1; integer j;
  always_comb begin q1='0; for(j=0;j<NB3;j=j+1) if (sel_blk==j[2:0]) q1=bq[j]; end
  logic [NB-1:0] q2; always_ff @(posedge clk) q2<=q1; assign rd_q=q2;
endmodule
