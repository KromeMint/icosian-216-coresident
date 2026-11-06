`timescale 1ns/1ps
// Board top for the INJECTABLE A+B 216. PS clock/reset + VIO + the engine. NO ILA.
// ring216_inj has NO rst port -- clk and enable only; it self-seeds from FF INIT.
// INJECTION: 6 injectable cells on the diagonal (block b -> its cell b). MEASURED: 6 cells
// reach 612/612 orbits and all 25,920 nodes; 1 cell reaches 198/612. One-hot constant-index
// override: +3,257 LUT/cell vs +10,351 and 2 CARRY8 for a variable part-select.
// Dummy VIO probes at index 0 in BOTH directions -- the Xilinx index-0 width bug is real.
module top_216inj ();
  wire clk, resetn;
  bd_wrapper u_bd (.pl_clk0(clk), .pl_resetn0(resetn));
  wire       dmy_o, en_vio, inj_en;
  wire [2:0] sel_blk, sel_cell, rd_plate, inj_blk, inj_plate;
  wire [6:0] rd_slot, inj_slot, inj_val, rd_q;
  vio_0 u_vio (.clk(clk),
    .probe_in0(1'b0), .probe_in1(rd_q),
    .probe_out0(dmy_o),    .probe_out1(en_vio),
    .probe_out2(sel_blk),  .probe_out3(sel_cell),
    .probe_out4(rd_plate), .probe_out5(rd_slot),
    .probe_out6(inj_en),   .probe_out7(inj_blk),
    .probe_out8(inj_plate),.probe_out9(inj_slot), .probe_out10(inj_val));
  ring216_inj #(.NB(7), .EN3(1'b1), .EN4(1'b1)) u_eng (
      .clk(clk), .enable(en_vio & resetn),
      .inj_en(inj_en), .inj_blk(inj_blk), .inj_plate(inj_plate),
      .inj_slot(inj_slot), .inj_val(inj_val),
      .sel_blk(sel_blk), .sel_cell(sel_cell),
      .rd_plate(rd_plate), .rd_slot(rd_slot), .rd_q(rd_q));
endmodule
