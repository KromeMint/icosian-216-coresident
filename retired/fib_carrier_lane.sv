`timescale 1ns/1ps
// NATIVE Fibonacci state on the carrier: 4 lanes x 30 open positions, one golden pair per cell.
// Cell n of a lane holds phi^n * seed, reached by n PHI-STEPS -- each step one add, 0 DSP.
// This REPLACES Q[n] = F(n-1)A + F(n)B: you do not evaluate the closed form, you are AT cell n.
// The open-string boundary is enforced by a per-lane length counter: STEP is refused at 30,
// so the recurrence never wraps 29->0 (phi is not a root of unity; a closed Fibonacci cycle
// has only the zero solution).
// RDMODE 0 = NATIVE fixed tap: the readout is a LITERAL cell index, folded at elaboration.
// RDMODE 1 = INDEXED read: rd_cell/rd_lane are runtime signals -> a 120:1 mux over 32-bit words.
//            Kept as the CONTROL, because that is the conventional construction.
module fib_carrier_lane #(parameter int W=32, parameter int NL=4, parameter int NC=30,
                          parameter int RDMODE=0, parameter int TAPC=29, parameter int TAPL=0) (
  input  logic clk, rst,
  input  logic [1:0] op,                 // 0 HOLD  1 SEED  2 STEP(fwd)  3 STEP_BACK(inv)
  input  logic [1:0] lane,
  input  logic signed [W-1:0] seed_a, seed_b,
  input  logic [4:0] rd_cell,
  input  logic [1:0] rd_lane,
  output logic signed [W-1:0] rd_a, rd_b,
  output logic rd_valid,
  output logic [5:0] len0, len1, len2, len3,
  output logic [3:0] ovf_lane
);
  localparam int HOLD=0, SEED=1, STEP=2, BACK=3;
  logic signed [W-1:0] ca [0:NL-1][0:NC-1];
  logic signed [W-1:0] cb [0:NL-1][0:NC-1];
  logic [5:0] len [0:NL-1];
  logic [3:0] ovf;

  // the phi-step and its inverse, constants as PARAMETERS -> fold to adds, no DSP
  logic signed [W-1:0] fa, fb, ba, bb; logic fo, bo;
  logic signed [W-1:0] tipa, tipb;      // the lane's current tip pair
  assign tipa = (len[lane]==0) ? '0 : ca[lane][len[lane]-1];
  assign tipb = (len[lane]==0) ? '0 : cb[lane][len[lane]-1];
  golden_mul_cp #(.W(W),.CA(0), .CB(1)) u_fwd (.x(tipa),.y(tipb),.ya(fa),.yb(fb),.ovf(fo));
  golden_mul_cp #(.W(W),.CA(-1),.CB(1)) u_inv (.x(tipa),.y(tipb),.ya(ba),.yb(bb),.ovf(bo));

  always_ff @(posedge clk) begin
    if (rst) begin
      for (int l=0;l<NL;l++) begin
        len[l] <= 0; ovf[l] <= 1'b0;
        for (int c=0;c<NC;c++) begin ca[l][c] <= '0; cb[l][c] <= '0; end
      end
    end else begin
      case (op)
        SEED: begin
          ca[lane][0] <= seed_a; cb[lane][0] <= seed_b;
          len[lane] <= 6'd1; ovf[lane] <= 1'b0;
        end
        STEP: if (len[lane] >= 1 && len[lane] < NC) begin   // <-- the 30 boundary. no wrap.
          if (fo) ovf[lane] <= 1'b1;
          else begin
            ca[lane][len[lane]] <= fa; cb[lane][len[lane]] <= fb;
            len[lane] <= len[lane] + 6'd1;
          end
        end
        BACK: if (len[lane] >= 2) begin                     // retract the tip, losslessly
          ca[lane][len[lane]-1] <= '0; cb[lane][len[lane]-1] <= '0;
          len[lane] <= len[lane] - 6'd1;
        end
        default: ;
      endcase
    end
  end
  generate
    if (RDMODE == 0) begin : g_tap          // fixed tap: literal indices, no mux
      assign rd_a = ca[TAPL][TAPC];
      assign rd_b = cb[TAPL][TAPC];
      assign rd_valid = (TAPC < len[TAPL]);
    end else begin : g_idx                  // runtime index: the control
      assign rd_a = ca[rd_lane][rd_cell];
      assign rd_b = cb[rd_lane][rd_cell];
      assign rd_valid = (rd_cell < len[rd_lane]);
    end
  endgenerate
  assign len0=len[0]; assign len1=len[1]; assign len2=len[2]; assign len3=len[3];
  assign ovf_lane = ovf;
endmodule
