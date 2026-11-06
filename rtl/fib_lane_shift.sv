`timescale 1ns/1ps
// NATIVE Fibonacci lane, SHIFT form. No write index, no read index.
// The string moves under a FIXED port: STEP shifts every cell one place and inserts the
// phi-step of the old head at cell 0. So cell c holds phi^-c of the head, i.e. the lane is
// its own history and the tap is always at a literal position.
//   STEP:  ca[c] <= ca[c-1]   for c>0 ;  ca[0] <= phi_step(ca[0],cb[0])
//   BACK:  ca[c] <= ca[c+1]   (shift the other way; the head returns by phi^-1)
// Boundary: len saturates at NC, so nothing wraps 29->0.
module fib_lane_shift #(parameter int W=32, parameter int NL=4, parameter int NC=30) (
  input  logic clk, rst,
  input  logic [1:0] op,                  // 0 HOLD 1 SEED 2 STEP 3 BACK
  input  logic [1:0] lane,
  input  logic signed [W-1:0] seed_a, seed_b,
  output logic signed [W-1:0] head_a0, head_b0,   // FIXED taps: lane 0 head
  output logic signed [W-1:0] tail_a0, tail_b0,   // FIXED taps: lane 0 cell NC-1
  output logic [5:0] len0,
  output logic [3:0] ovf_lane
);
  localparam int HOLD=0, SEED=1, STEP=2, BACK=3;
  logic signed [W-1:0] ca [0:NL-1][0:NC-1];
  logic signed [W-1:0] cb [0:NL-1][0:NC-1];
  logic [5:0] len [0:NL-1];
  logic [3:0] ovf;
  // one phi-step per lane, on that lane's HEAD -- fixed index, no mux
  logic signed [W-1:0] fa [0:NL-1], fb [0:NL-1], ba [0:NL-1], bb [0:NL-1];
  logic fo [0:NL-1], bo [0:NL-1];
  genvar l;
  generate for (l=0;l<NL;l++) begin : g_step
    golden_mul_cp #(.W(W),.CA(0), .CB(1)) u_f (.x(ca[l][0]),.y(cb[l][0]),.ya(fa[l]),.yb(fb[l]),.ovf(fo[l]));
    golden_mul_cp #(.W(W),.CA(-1),.CB(1)) u_i (.x(ca[l][0]),.y(cb[l][0]),.ya(ba[l]),.yb(bb[l]),.ovf(bo[l]));
  end endgenerate

  always_ff @(posedge clk) begin
    if (rst) begin
      for (int i=0;i<NL;i++) begin
        len[i] <= 0; ovf[i] <= 1'b0;
        for (int c=0;c<NC;c++) begin ca[i][c] <= '0; cb[i][c] <= '0; end
      end
    end else begin
      for (int i=0;i<NL;i++) begin
        if (lane == i[1:0]) begin
          case (op)
            SEED: begin
              ca[i][0] <= seed_a; cb[i][0] <= seed_b;
              for (int c=1;c<NC;c++) begin ca[i][c] <= '0; cb[i][c] <= '0; end
              len[i] <= 6'd1; ovf[i] <= 1'b0;
            end
            STEP: if (len[i] >= 1 && len[i] < NC) begin
              if (fo[i]) ovf[i] <= 1'b1;
              else begin
                for (int c=NC-1;c>0;c--) begin ca[i][c] <= ca[i][c-1]; cb[i][c] <= cb[i][c-1]; end
                ca[i][0] <= fa[i]; cb[i][0] <= fb[i];
                len[i] <= len[i] + 6'd1;
              end
            end
            BACK: if (len[i] >= 2) begin
              for (int c=0;c<NC-1;c++) begin ca[i][c] <= ca[i][c+1]; cb[i][c] <= cb[i][c+1]; end
              ca[i][NC-1] <= '0; cb[i][NC-1] <= '0;
              len[i] <= len[i] - 6'd1;
            end
            default: ;
          endcase
        end
      end
    end
  end
  assign head_a0 = ca[0][0];     assign head_b0 = cb[0][0];
  assign tail_a0 = ca[0][NC-1];  assign tail_b0 = cb[0][NC-1];
  assign len0 = len[0];
  assign ovf_lane = ovf;
endmodule
