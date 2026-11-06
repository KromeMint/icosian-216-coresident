`timescale 1ns/1ps
// ONE resident Frobenius-fold candidate. phi^n mod n by n PHI-STEPS.
//   step:  (a,b) -> (b, (a+b) mod n)
// mod n is a CONDITIONAL SUBTRACT, not a division: a,b < n so a+b < 2n.
// NO MULTIPLIER. One add, one compare-subtract, one counter decrement.
// Verdict when the counter expires:
//   n = +-1 mod 5 (split) -> phi^n must be phi    = (0,1)
//   n = +-2 mod 5 (inert) -> phi^n must be 1-phi  = (1,n-1)
module fold_cell #(parameter int W=32) (
  input  logic clk, rst,
  input  logic load,
  input  logic [W-1:0] n_in,
  input  logic [2:0]   r5_in,        // n mod 5, computed host-side once
  input  logic step,
  output logic done, verdict, busy
);
  logic [W-1:0] a, b, n, ctr;
  logic [2:0]   r5;
  wire [W:0]    sum  = {1'b0,a} + {1'b0,b};
  wire [W:0]    red  = sum - {1'b0,n};
  wire [W-1:0]  nxt  = (red[W]) ? sum[W-1:0] : red[W-1:0];   // conditional subtract
  wire split = (r5 == 3'd1) || (r5 == 3'd4);
  always_ff @(posedge clk) begin
    if (rst) begin a<='0; b<='0; n<='0; ctr<='0; r5<='0; done<=1'b0; verdict<=1'b0; busy<=1'b0; end
    else if (load) begin
      a <= {{(W-1){1'b0}},1'b1};     // phi^0 = 1 + 0*phi
      b <= '0;
      n <= n_in; ctr <= n_in; r5 <= r5_in; done <= 1'b0; verdict <= 1'b0; busy <= 1'b1;
    end else if (step && busy) begin
      if (ctr == '0) begin
        busy <= 1'b0; done <= 1'b1;
        verdict <= split ? ((a=='0) && (b=={{(W-1){1'b0}},1'b1}))
                         : ((a=={{(W-1){1'b0}},1'b1}) && (b==(n-1)));
      end else begin
        a <= b; b <= nxt; ctr <= ctr - 1'b1;
      end
    end
  end
endmodule

// K resident candidates, one tick advances ALL of them.
module fold_bank #(parameter int W=32, parameter int K=64) (
  input  logic clk, rst, step,
  input  logic load,
  input  logic [W-1:0] n_in,
  input  logic [2:0]   r5_in,
  input  logic [15:0]  sel,          // which cell to load
  output logic [K-1:0] done, verdict, busy
);
  genvar i;
  generate for (i=0;i<K;i++) begin : c
    fold_cell #(.W(W)) u (.clk(clk), .rst(rst), .load(load && (sel==i[15:0])),
                          .n_in(n_in), .r5_in(r5_in), .step(step),
                          .done(done[i]), .verdict(verdict[i]), .busy(busy[i]));
  end endgenerate
endmodule
