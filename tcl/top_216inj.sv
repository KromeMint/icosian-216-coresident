`timescale 1ns/1ps
// Board top for the INJECTABLE A+B 216. PS clock/reset + VIO + the engine. NO ILA.
//
// ⛔⛔⛔ THE SEQUENCER IS IN FABRIC BECAUSE IT HAS TO BE. Jip caught this 061520Z: a VIO commit
//   takes MILLISECONDS -- ~5,000,000 cycles at 100 MHz -- so nothing the host asserts can last
//   one cycle. Holding a raw inject probe high re-forces the target node EVERY cycle, so the
//   label never leaves as a POINT perturbation: a copy departs each tick and smears inj_val
//   along the whole orbit segment, while the oracle predicts exactly ONE overridden node.
//   ⇒ run_go and inj_arm are LEVELS. ring216_inj edge-detects them, runs EXACTLY run_n ticks,
//     and fires the override on tick 1 ONLY.
//   ⇒ This is September's proven shape, verified on silicon in `perm_cpu_top.sv`: the host
//     holds `run` and the FABRIC decides when to stop (`halted`), with `tick_count` READ BACK
//     so the host measures the tick count instead of assuming it. Here: `busy` + `ticks_done`.
//
// ORACLE CONTRACT -- after a run of N ticks with inj_arm high:
//     background state = P^N (seed)
//     injected label   = at node P^(N-1) (x0)
//   because the override lands POST-TICK on tick 1 and then rides N-1 further ticks.
//   `analysis/check_silicon.py --inject GP SLOT VAL --ticks N` asserts exactly this.
//
// INJECTION: 6 injectable cells on the diagonal (block b -> its cell b). MEASURED: 6 cells
// reach 612/612 orbits and all 25,920 nodes; 1 cell reaches 198/612. One-hot constant-index
// override: +3,257 LUT/cell vs +10,351 and 2 CARRY8 for a variable part-select.
//
// Dummy VIO probes at index 0 in BOTH directions -- the Xilinx index-0 width bug is real: a
// 4-bit probe_out0 once synthesized as 1-bit.
module top_216inj ();
  wire clk, resetn;
  bd_wrapper u_bd (.pl_clk0(clk), .pl_resetn0(resetn));

  wire        dmy_o, run_go, inj_arm;
  wire [15:0] run_n;
  wire [2:0]  inj_blk, inj_plate, sel_blk, sel_cell, rd_plate;
  wire [6:0]  inj_slot, inj_val, rd_slot, rd_q;
  wire [15:0] ticks_done;
  wire        busy;

  vio_0 u_vio (.clk(clk),
    .probe_in0(1'b0), .probe_in1(rd_q), .probe_in2(ticks_done), .probe_in3(busy),
    .probe_out0(dmy_o),
    .probe_out1(run_go),    .probe_out2(run_n),     .probe_out3(inj_arm),
    .probe_out4(inj_blk),   .probe_out5(inj_plate), .probe_out6(inj_slot),
    .probe_out7(inj_val),   .probe_out8(sel_blk),   .probe_out9(sel_cell),
    .probe_out10(rd_plate), .probe_out11(rd_slot));

  ring216_inj #(.NB(7), .EN3(1'b1), .EN4(1'b1)) u_eng (
      .clk(clk),
      .run_go(run_go & resetn), .run_n(run_n), .inj_arm(inj_arm),
      .inj_blk(inj_blk), .inj_plate(inj_plate),
      .inj_slot(inj_slot), .inj_val(inj_val),
      .sel_blk(sel_blk), .sel_cell(sel_cell),
      .rd_plate(rd_plate), .rd_slot(rd_slot), .rd_q(rd_q),
      .ticks_done(ticks_done), .busy(busy));
endmodule
