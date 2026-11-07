// GENERATED -- level 2: 6 cells ringed on SEAM2; SEAM3 passes THROUGH to ports.
// ⛔ DIR=+1 is the UP arm, DIR=-1 is the DOWN arm. MEASURED `071450Z`: the inverse's
//   inter-cell deltas are EXACTLY the negation of the up arm's --
//      UP   {5:432, 30:2592, 35:4752}   DOWN {1:4752, 6:2592, 31:432}
//      negated UP deltas == DOWN deltas : True
//   Same three rings, same edge counts, traversed backwards. The CELL module is already
//   36/36 cell-invariant with 504 intra-cell edges in BOTH arms, so the whole difference
//   is these ring connections. Not a re-plumb -- a direction flip.
module ring36_down #(parameter int NB=7, parameter int BID=0, parameter int INJ_CELL=-1,
                    parameter int DIR=1) (
    input  logic clk, input logic enable,
    input  logic inj_fire,
    input  logic [2:0] inj_plate, input logic [6:0] inj_slot,
    input  logic [NB-1:0] inj_val,
    input  logic [3023:0] s3_in,  output logic [3023:0] s3_out,
    input  logic [3023:0] s4_in,  output logic [3023:0] s4_out,
    input  logic [2:0] sel_cell, input logic [2:0] rd_plate, input logic [6:0] rd_slot,
    output logic [NB-1:0] rd_q);
  localparam int NC=6;
  logic [503:0] s2 [0:NC-1];
  logic [NB-1:0] cq [0:NC-1];
  genvar c;
  generate for (c=0;c<NC;c++) begin: u_cell
    cell6_inj #(.NB(NB), .GID(BID*6+c), .HAS_INJ(c==INJ_CELL)) u (
      .clk(clk), .enable(enable),
      .inj_fire(inj_fire), .inj_plate(inj_plate), .inj_slot(inj_slot), .inj_val(inj_val),
      .s2_in(s2[(c+NC+DIR)%NC]), .s2_out(s2[c]),
      .s3_in(s3_in[c*504 +: 504]), .s3_out(s3_out[c*504 +: 504]),
      .s4_in(s4_in[c*504 +: 504]), .s4_out(s4_out[c*504 +: 504]),
      .rd_plate(rd_plate), .rd_slot(rd_slot), .rd_q(cq[c]));
  end endgenerate
  logic [NB-1:0] q1; integer j;
  always_comb begin q1='0; for(j=0;j<NC;j=j+1) if (sel_cell==j[2:0]) q1=cq[j]; end
  logic [NB-1:0] q2; always_ff @(posedge clk) q2<=q1; assign rd_q=q2;
endmodule
