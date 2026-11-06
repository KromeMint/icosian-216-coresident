`timescale 1ns/1ps
// Registered harness so the native observers are measured under the SAME clocked,
// default-toggle-rate assumptions as the November sequential decoder. Inputs and
// outputs registered at the same 10 ns period; the observer logic is unchanged.
module norm_clocked #(parameter int W=3) (
  input logic clk,
  input logic signed [W-1:0] i0,i1,i2,i3,i4,i5,i6,i7,
  output logic ok_q, output logic signed [2*W-1:0] na_q, nb_q
);
  logic signed [W-1:0] a0,b0,a1,b1,a2,b2,a3,b3;
  always_ff @(posedge clk) begin
    a0<=i0; b0<=i1; a1<=i2; b1<=i3; a2<=i4; b2<=i5; a3<=i6; b3<=i7;
  end
  logic signed [2*W-1:0] na,nb; logic ok;
  norm_cert #(.W(W)) u(.a0,.b0,.a1,.b1,.a2,.b2,.a3,.b3,.na,.nb,.ok);
  always_ff @(posedge clk) begin ok_q<=ok; na_q<=na; nb_q<=nb; end
endmodule

module dipole_clocked #(parameter int W=32, parameter int N=120) (
  input logic clk,
  input logic [N*2*W-1:0] child_i, input logic [N-1:0] valid_i,
  output logic [N-1:0] cert_q, output logic [7:0] n_cert_q, n_active_q
);
  logic [N*2*W-1:0] child; logic [N-1:0] valid;
  always_ff @(posedge clk) begin child<=child_i; valid<=valid_i; end
  logic [N-1:0] cert, active; logic [7:0] nc, na;
  dipole_field #(.W(W),.N(N)) u(.child(child),.valid(valid),.cert(cert),.active(active),
                                .n_cert(nc),.n_active(na));
  always_ff @(posedge clk) begin cert_q<=cert; n_cert_q<=nc; n_active_q<=na; end
endmodule
