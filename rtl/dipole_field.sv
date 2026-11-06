`timescale 1ns/1ps
// 120-node dipole certifier field: one cert per node against its orbit predecessor.
// Reports WHICH slots are isolated self-certified perturbations, and how many.
module dipole_field #(parameter int W=32, parameter int N=120) (
  input  logic [N*2*W-1:0] child,     // the residual field, {a,b} per node
  input  logic [N-1:0]     valid,
  output logic [N-1:0]     cert,      // isolated, self-certified single perturbation
  output logic [N-1:0]     active,    // nonzero residual present
  output logic [7:0]       n_cert, n_active
);
  genvar i;
  generate for (i=0;i<N;i++) begin : g
    localparam int P = (i==0) ? N-1 : i-1;     // orbit predecessor, literal per instance
    dipole_cert #(.W(W)) u (
      .pa(child[(P*2  )*W +: W]), .pb(child[(P*2+1)*W +: W]),
      .ca(child[(i*2  )*W +: W]), .cb(child[(i*2+1)*W +: W]),
      .pv(valid[P]), .cv(valid[i]),
      .cert(cert[i]), .active(active[i]));
  end endgenerate
  integer k;
  always_comb begin
    n_cert = 8'd0; n_active = 8'd0;
    for (k=0;k<N;k++) begin
      n_cert   = n_cert   + {7'd0, cert[k]};
      n_active = n_active + {7'd0, active[k]};
    end
  end
endmodule
