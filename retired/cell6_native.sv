`timescale 1ns/1ps
// GENERATED from golden_cell6's OWN tick table (perm_cell6.txt) -- not retyped.
//
// NATIVE payload: EVERY node carries a golden pair (a,b), and the payload is TRANSPORTED
// by the same permutation as the label. The seam transform `across` is applied ONLY on the
// 12 cross-plate edges -- 'the seam does the talking, the phi-body does the computing'.
//
// WHY: golden_cell6 pins the payload to 12 fixed nodes (arch 107..118). That set is NOT
// closed under C -- C(107..118) lands entirely outside it, across three carrier loops. So
// the only dynamic available on a fixed set is an involution, which makes every node a
// 2-state constant, which forces a runtime WRITE ADDRESS to give each node entropy, which
// is where 600 MUXF7 + 294 MUXF8 came from. Let the payload CIRCULATE and the address is
// not needed: one fixed injection port reaches every node in <=30 ticks.
//
// Expect 0 DSP, 0 MUXF7, 0 MUXF8. FF = NP*120*(NB + 2W).
`default_nettype none
module cell6_native #(parameter int W=16, parameter int NB=7, parameter int NP=6) (
    input  var logic clk, input var logic enable,
    input  var logic inj_en,                       // ONE port. No address.
    input  var logic signed [W-1:0] inj_a, inj_b,
    output var logic [NB-1:0]       tap_label,     // fixed tap, literal index
    output var logic signed [W-1:0] tap_a, tap_b,
    output var logic                ovf);
  localparam int N = NP*120;
  logic [N*NB-1:0]  sq, ns;
  logic signed [N*W-1:0] pa, pb, na_, nb_;
  logic [NP*12-1:0] xo;
  integer p;
  initial begin
    for (int ip=0; ip<NP; ip++) for (int k=0; k<120; k++) begin
      sq[(ip*120+k)*NB +: NB] = ((k*37)+11+ip) % 128;
      pa[(ip*120+k)*W  +: W] = W'(((ip*120+k)*7+1) % 64);
      pb[(ip*120+k)*W  +: W] = W'(((ip*120+k)*5+3) % 64);
    end
  end
  // ---- one combinational tick: label AND payload move together ----
  always_comb begin
    ns='0; na_='0; nb_='0; xo='0;
    for (p=0;p<NP;p=p+1) begin
      ns[(((p+1)%NP)*120+108)*NB +: NB] = sq[(p*120+0)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+108)*W +: W] = pa[(p*120+0)*W +: W];
      nb_[(((p+1)%NP)*120+108)*W +: W] = pa[(p*120+0)*W +: W] - pb[(p*120+0)*W +: W];
      xo[p*12+0] = 1'b0;  // ovf detector OFF by default -- see note
      ns[(p*120+114)*NB +: NB] = sq[(p*120+1)*NB +: NB];
      na_[(p*120+114)*W +: W] = pa[(p*120+1)*W +: W];
      nb_[(p*120+114)*W +: W] = pb[(p*120+1)*W +: W];
      ns[(p*120+113)*NB +: NB] = sq[(p*120+2)*NB +: NB];
      na_[(p*120+113)*W +: W] = pa[(p*120+2)*W +: W];
      nb_[(p*120+113)*W +: W] = pb[(p*120+2)*W +: W];
      ns[(p*120+119)*NB +: NB] = sq[(p*120+3)*NB +: NB];
      na_[(p*120+119)*W +: W] = pa[(p*120+3)*W +: W];
      nb_[(p*120+119)*W +: W] = pb[(p*120+3)*W +: W];
      ns[(p*120+94)*NB +: NB] = sq[(p*120+4)*NB +: NB];
      na_[(p*120+94)*W +: W] = pa[(p*120+4)*W +: W];
      nb_[(p*120+94)*W +: W] = pb[(p*120+4)*W +: W];
      ns[(p*120+110)*NB +: NB] = sq[(p*120+5)*NB +: NB];
      na_[(p*120+110)*W +: W] = pa[(p*120+5)*W +: W];
      nb_[(p*120+110)*W +: W] = pb[(p*120+5)*W +: W];
      ns[(p*120+92)*NB +: NB] = sq[(p*120+6)*NB +: NB];
      na_[(p*120+92)*W +: W] = pa[(p*120+6)*W +: W];
      nb_[(p*120+92)*W +: W] = pb[(p*120+6)*W +: W];
      ns[(p*120+109)*NB +: NB] = sq[(p*120+7)*NB +: NB];
      na_[(p*120+109)*W +: W] = pa[(p*120+7)*W +: W];
      nb_[(p*120+109)*W +: W] = pb[(p*120+7)*W +: W];
      ns[(p*120+91)*NB +: NB] = sq[(p*120+8)*NB +: NB];
      na_[(p*120+91)*W +: W] = pa[(p*120+8)*W +: W];
      nb_[(p*120+91)*W +: W] = pb[(p*120+8)*W +: W];
      ns[(p*120+107)*NB +: NB] = sq[(p*120+9)*NB +: NB];
      na_[(p*120+107)*W +: W] = pa[(p*120+9)*W +: W];
      nb_[(p*120+107)*W +: W] = pb[(p*120+9)*W +: W];
      ns[(p*120+76)*NB +: NB] = sq[(p*120+10)*NB +: NB];
      na_[(p*120+76)*W +: W] = pa[(p*120+10)*W +: W];
      nb_[(p*120+76)*W +: W] = pb[(p*120+10)*W +: W];
      ns[(p*120+88)*NB +: NB] = sq[(p*120+11)*NB +: NB];
      na_[(p*120+88)*W +: W] = pa[(p*120+11)*W +: W];
      nb_[(p*120+88)*W +: W] = pb[(p*120+11)*W +: W];
      ns[(p*120+87)*NB +: NB] = sq[(p*120+12)*NB +: NB];
      na_[(p*120+87)*W +: W] = pa[(p*120+12)*W +: W];
      nb_[(p*120+87)*W +: W] = pb[(p*120+12)*W +: W];
      ns[(((p+1)%NP)*120+118)*NB +: NB] = sq[(p*120+13)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+118)*W +: W] = pa[(p*120+13)*W +: W];
      nb_[(((p+1)%NP)*120+118)*W +: W] = pa[(p*120+13)*W +: W] - pb[(p*120+13)*W +: W];
      xo[p*12+1] = 1'b0;  // ovf detector OFF by default -- see note
      ns[(p*120+100)*NB +: NB] = sq[(p*120+14)*NB +: NB];
      na_[(p*120+100)*W +: W] = pa[(p*120+14)*W +: W];
      nb_[(p*120+100)*W +: W] = pb[(p*120+14)*W +: W];
      ns[(p*120+116)*NB +: NB] = sq[(p*120+15)*NB +: NB];
      na_[(p*120+116)*W +: W] = pa[(p*120+15)*W +: W];
      nb_[(p*120+116)*W +: W] = pb[(p*120+15)*W +: W];
      ns[(p*120+82)*NB +: NB] = sq[(p*120+16)*NB +: NB];
      na_[(p*120+82)*W +: W] = pa[(p*120+16)*W +: W];
      nb_[(p*120+82)*W +: W] = pb[(p*120+16)*W +: W];
      ns[(p*120+115)*NB +: NB] = sq[(p*120+17)*NB +: NB];
      na_[(p*120+115)*W +: W] = pa[(p*120+17)*W +: W];
      nb_[(p*120+115)*W +: W] = pb[(p*120+17)*W +: W];
      ns[(p*120+81)*NB +: NB] = sq[(p*120+18)*NB +: NB];
      na_[(p*120+81)*W +: W] = pa[(p*120+18)*W +: W];
      nb_[(p*120+81)*W +: W] = pb[(p*120+18)*W +: W];
      ns[(p*120+98)*NB +: NB] = sq[(p*120+19)*NB +: NB];
      na_[(p*120+98)*W +: W] = pa[(p*120+19)*W +: W];
      nb_[(p*120+98)*W +: W] = pb[(p*120+19)*W +: W];
      ns[(p*120+97)*NB +: NB] = sq[(p*120+20)*NB +: NB];
      na_[(p*120+97)*W +: W] = pa[(p*120+20)*W +: W];
      nb_[(p*120+97)*W +: W] = pb[(p*120+20)*W +: W];
      ns[(p*120+112)*NB +: NB] = sq[(p*120+21)*NB +: NB];
      na_[(p*120+112)*W +: W] = pa[(p*120+21)*W +: W];
      nb_[(p*120+112)*W +: W] = pb[(p*120+21)*W +: W];
      ns[(p*120+53)*NB +: NB] = sq[(p*120+22)*NB +: NB];
      na_[(p*120+53)*W +: W] = pa[(p*120+22)*W +: W];
      nb_[(p*120+53)*W +: W] = pb[(p*120+22)*W +: W];
      ns[(p*120+111)*NB +: NB] = sq[(p*120+23)*NB +: NB];
      na_[(p*120+111)*W +: W] = pa[(p*120+23)*W +: W];
      nb_[(p*120+111)*W +: W] = pb[(p*120+23)*W +: W];
      ns[(p*120+52)*NB +: NB] = sq[(p*120+24)*NB +: NB];
      na_[(p*120+52)*W +: W] = pa[(p*120+24)*W +: W];
      nb_[(p*120+52)*W +: W] = pb[(p*120+24)*W +: W];
      ns[(p*120+78)*NB +: NB] = sq[(p*120+25)*NB +: NB];
      na_[(p*120+78)*W +: W] = pa[(p*120+25)*W +: W];
      nb_[(p*120+78)*W +: W] = pb[(p*120+25)*W +: W];
      ns[(p*120+77)*NB +: NB] = sq[(p*120+26)*NB +: NB];
      na_[(p*120+77)*W +: W] = pa[(p*120+26)*W +: W];
      nb_[(p*120+77)*W +: W] = pb[(p*120+26)*W +: W];
      ns[(p*120+90)*NB +: NB] = sq[(p*120+27)*NB +: NB];
      na_[(p*120+90)*W +: W] = pa[(p*120+27)*W +: W];
      nb_[(p*120+90)*W +: W] = pb[(p*120+27)*W +: W];
      ns[(p*120+49)*NB +: NB] = sq[(p*120+28)*NB +: NB];
      na_[(p*120+49)*W +: W] = pa[(p*120+28)*W +: W];
      nb_[(p*120+49)*W +: W] = pb[(p*120+28)*W +: W];
      ns[(p*120+89)*NB +: NB] = sq[(p*120+29)*NB +: NB];
      na_[(p*120+89)*W +: W] = pa[(p*120+29)*W +: W];
      nb_[(p*120+89)*W +: W] = pb[(p*120+29)*W +: W];
      ns[(p*120+48)*NB +: NB] = sq[(p*120+30)*NB +: NB];
      na_[(p*120+48)*W +: W] = pa[(p*120+30)*W +: W];
      nb_[(p*120+48)*W +: W] = pb[(p*120+30)*W +: W];
      ns[(p*120+75)*NB +: NB] = sq[(p*120+31)*NB +: NB];
      na_[(p*120+75)*W +: W] = pa[(p*120+31)*W +: W];
      nb_[(p*120+75)*W +: W] = pb[(p*120+31)*W +: W];
      ns[(((p+1)%NP)*120+45)*NB +: NB] = sq[(p*120+32)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+45)*W +: W] = pa[(p*120+32)*W +: W];
      nb_[(((p+1)%NP)*120+45)*W +: W] = pa[(p*120+32)*W +: W] - pb[(p*120+32)*W +: W];
      xo[p*12+2] = 1'b0;  // ovf detector OFF by default -- see note
      ns[(p*120+104)*NB +: NB] = sq[(p*120+33)*NB +: NB];
      na_[(p*120+104)*W +: W] = pa[(p*120+33)*W +: W];
      nb_[(p*120+104)*W +: W] = pb[(p*120+33)*W +: W];
      ns[(p*120+103)*NB +: NB] = sq[(p*120+34)*NB +: NB];
      na_[(p*120+103)*W +: W] = pa[(p*120+34)*W +: W];
      nb_[(p*120+103)*W +: W] = pb[(p*120+34)*W +: W];
      ns[(p*120+117)*NB +: NB] = sq[(p*120+35)*NB +: NB];
      na_[(p*120+117)*W +: W] = pa[(p*120+35)*W +: W];
      nb_[(p*120+117)*W +: W] = pb[(p*120+35)*W +: W];
      ns[(p*120+61)*NB +: NB] = sq[(p*120+36)*NB +: NB];
      na_[(p*120+61)*W +: W] = pa[(p*120+36)*W +: W];
      nb_[(p*120+61)*W +: W] = pb[(p*120+36)*W +: W];
      ns[(p*120+96)*NB +: NB] = sq[(p*120+37)*NB +: NB];
      na_[(p*120+96)*W +: W] = pa[(p*120+37)*W +: W];
      nb_[(p*120+96)*W +: W] = pb[(p*120+37)*W +: W];
      ns[(p*120+57)*NB +: NB] = sq[(p*120+38)*NB +: NB];
      na_[(p*120+57)*W +: W] = pa[(p*120+38)*W +: W];
      nb_[(p*120+57)*W +: W] = pb[(p*120+38)*W +: W];
      ns[(p*120+95)*NB +: NB] = sq[(p*120+39)*NB +: NB];
      na_[(p*120+95)*W +: W] = pa[(p*120+39)*W +: W];
      nb_[(p*120+95)*W +: W] = pb[(p*120+39)*W +: W];
      ns[(p*120+56)*NB +: NB] = sq[(p*120+40)*NB +: NB];
      na_[(p*120+56)*W +: W] = pa[(p*120+40)*W +: W];
      nb_[(p*120+56)*W +: W] = pb[(p*120+40)*W +: W];
      ns[(p*120+93)*NB +: NB] = sq[(p*120+41)*NB +: NB];
      na_[(p*120+93)*W +: W] = pa[(p*120+41)*W +: W];
      nb_[(p*120+93)*W +: W] = pb[(p*120+41)*W +: W];
      ns[(p*120+34)*NB +: NB] = sq[(p*120+42)*NB +: NB];
      na_[(p*120+34)*W +: W] = pa[(p*120+42)*W +: W];
      nb_[(p*120+34)*W +: W] = pb[(p*120+42)*W +: W];
      ns[(p*120+47)*NB +: NB] = sq[(p*120+43)*NB +: NB];
      na_[(p*120+47)*W +: W] = pa[(p*120+43)*W +: W];
      nb_[(p*120+47)*W +: W] = pb[(p*120+43)*W +: W];
      ns[(p*120+46)*NB +: NB] = sq[(p*120+44)*NB +: NB];
      na_[(p*120+46)*W +: W] = pa[(p*120+44)*W +: W];
      nb_[(p*120+46)*W +: W] = pb[(p*120+44)*W +: W];
      ns[(p*120+86)*NB +: NB] = sq[(p*120+45)*NB +: NB];
      na_[(p*120+86)*W +: W] = pa[(p*120+45)*W +: W];
      nb_[(p*120+86)*W +: W] = pb[(p*120+45)*W +: W];
      ns[(p*120+106)*NB +: NB] = sq[(p*120+46)*NB +: NB];
      na_[(p*120+106)*W +: W] = pa[(p*120+46)*W +: W];
      nb_[(p*120+106)*W +: W] = pb[(p*120+46)*W +: W];
      ns[(p*120+69)*NB +: NB] = sq[(p*120+47)*NB +: NB];
      na_[(p*120+69)*W +: W] = pa[(p*120+47)*W +: W];
      nb_[(p*120+69)*W +: W] = pb[(p*120+47)*W +: W];
      ns[(p*120+105)*NB +: NB] = sq[(p*120+48)*NB +: NB];
      na_[(p*120+105)*W +: W] = pa[(p*120+48)*W +: W];
      nb_[(p*120+105)*W +: W] = pb[(p*120+48)*W +: W];
      ns[(p*120+68)*NB +: NB] = sq[(p*120+49)*NB +: NB];
      na_[(p*120+68)*W +: W] = pa[(p*120+49)*W +: W];
      nb_[(p*120+68)*W +: W] = pb[(p*120+49)*W +: W];
      ns[(p*120+84)*NB +: NB] = sq[(p*120+50)*NB +: NB];
      na_[(p*120+84)*W +: W] = pa[(p*120+50)*W +: W];
      nb_[(p*120+84)*W +: W] = pb[(p*120+50)*W +: W];
      ns[(p*120+65)*NB +: NB] = sq[(p*120+51)*NB +: NB];
      na_[(p*120+65)*W +: W] = pa[(p*120+51)*W +: W];
      nb_[(p*120+65)*W +: W] = pb[(p*120+51)*W +: W];
      ns[(p*120+83)*NB +: NB] = sq[(p*120+52)*NB +: NB];
      na_[(p*120+83)*W +: W] = pa[(p*120+52)*W +: W];
      nb_[(p*120+83)*W +: W] = pb[(p*120+52)*W +: W];
      ns[(p*120+64)*NB +: NB] = sq[(p*120+53)*NB +: NB];
      na_[(p*120+64)*W +: W] = pa[(p*120+53)*W +: W];
      nb_[(p*120+64)*W +: W] = pb[(p*120+53)*W +: W];
      ns[(p*120+102)*NB +: NB] = sq[(p*120+54)*NB +: NB];
      na_[(p*120+102)*W +: W] = pa[(p*120+54)*W +: W];
      nb_[(p*120+102)*W +: W] = pb[(p*120+54)*W +: W];
      ns[(((p+1)%NP)*120+40)*NB +: NB] = sq[(p*120+55)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+40)*W +: W] = pa[(p*120+55)*W +: W];
      nb_[(((p+1)%NP)*120+40)*W +: W] = pa[(p*120+55)*W +: W] - pb[(p*120+55)*W +: W];
      xo[p*12+3] = 1'b0;  // ovf detector OFF by default -- see note
      ns[(p*120+101)*NB +: NB] = sq[(p*120+56)*NB +: NB];
      na_[(p*120+101)*W +: W] = pa[(p*120+56)*W +: W];
      nb_[(p*120+101)*W +: W] = pb[(p*120+56)*W +: W];
      ns[(((p+1)%NP)*120+39)*NB +: NB] = sq[(p*120+57)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+39)*W +: W] = pa[(p*120+57)*W +: W];
      nb_[(((p+1)%NP)*120+39)*W +: W] = pa[(p*120+57)*W +: W] - pb[(p*120+57)*W +: W];
      xo[p*12+4] = 1'b0;  // ovf detector OFF by default -- see note
      ns[(((p+1)%NP)*120+60)*NB +: NB] = sq[(p*120+58)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+60)*W +: W] = pa[(p*120+58)*W +: W];
      nb_[(((p+1)%NP)*120+60)*W +: W] = pa[(p*120+58)*W +: W] - pb[(p*120+58)*W +: W];
      xo[p*12+5] = 1'b0;  // ovf detector OFF by default -- see note
      ns[(p*120+99)*NB +: NB] = sq[(p*120+59)*NB +: NB];
      na_[(p*120+99)*W +: W] = pa[(p*120+59)*W +: W];
      nb_[(p*120+99)*W +: W] = pb[(p*120+59)*W +: W];
      ns[(p*120+20)*NB +: NB] = sq[(p*120+60)*NB +: NB];
      na_[(p*120+20)*W +: W] = pa[(p*120+60)*W +: W];
      nb_[(p*120+20)*W +: W] = pb[(p*120+60)*W +: W];
      ns[(((p+1)%NP)*120+59)*NB +: NB] = sq[(p*120+61)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+59)*W +: W] = pa[(p*120+61)*W +: W];
      nb_[(((p+1)%NP)*120+59)*W +: W] = pa[(p*120+61)*W +: W] - pb[(p*120+61)*W +: W];
      xo[p*12+6] = 1'b0;  // ovf detector OFF by default -- see note
      ns[(((p+1)%NP)*120+80)*NB +: NB] = sq[(p*120+62)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+80)*W +: W] = pa[(p*120+62)*W +: W];
      nb_[(((p+1)%NP)*120+80)*W +: W] = pa[(p*120+62)*W +: W] - pb[(p*120+62)*W +: W];
      xo[p*12+7] = 1'b0;  // ovf detector OFF by default -- see note
      ns[(p*120+18)*NB +: NB] = sq[(p*120+63)*NB +: NB];
      na_[(p*120+18)*W +: W] = pa[(p*120+63)*W +: W];
      nb_[(p*120+18)*W +: W] = pb[(p*120+63)*W +: W];
      ns[(((p+1)%NP)*120+79)*NB +: NB] = sq[(p*120+64)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+79)*W +: W] = pa[(p*120+64)*W +: W];
      nb_[(((p+1)%NP)*120+79)*W +: W] = pa[(p*120+64)*W +: W] - pb[(p*120+64)*W +: W];
      xo[p*12+8] = 1'b0;  // ovf detector OFF by default -- see note
      ns[(p*120+17)*NB +: NB] = sq[(p*120+65)*NB +: NB];
      na_[(p*120+17)*W +: W] = pa[(p*120+65)*W +: W];
      nb_[(p*120+17)*W +: W] = pb[(p*120+65)*W +: W];
      ns[(p*120+55)*NB +: NB] = sq[(p*120+66)*NB +: NB];
      na_[(p*120+55)*W +: W] = pa[(p*120+66)*W +: W];
      nb_[(p*120+55)*W +: W] = pb[(p*120+66)*W +: W];
      ns[(p*120+36)*NB +: NB] = sq[(p*120+67)*NB +: NB];
      na_[(p*120+36)*W +: W] = pa[(p*120+67)*W +: W];
      nb_[(p*120+36)*W +: W] = pb[(p*120+67)*W +: W];
      ns[(p*120+54)*NB +: NB] = sq[(p*120+68)*NB +: NB];
      na_[(p*120+54)*W +: W] = pa[(p*120+68)*W +: W];
      nb_[(p*120+54)*W +: W] = pb[(p*120+68)*W +: W];
      ns[(p*120+35)*NB +: NB] = sq[(p*120+69)*NB +: NB];
      na_[(p*120+35)*W +: W] = pa[(p*120+69)*W +: W];
      nb_[(p*120+35)*W +: W] = pb[(p*120+69)*W +: W];
      ns[(p*120+51)*NB +: NB] = sq[(p*120+70)*NB +: NB];
      na_[(p*120+51)*W +: W] = pa[(p*120+70)*W +: W];
      nb_[(p*120+51)*W +: W] = pb[(p*120+70)*W +: W];
      ns[(p*120+14)*NB +: NB] = sq[(p*120+71)*NB +: NB];
      na_[(p*120+14)*W +: W] = pa[(p*120+71)*W +: W];
      nb_[(p*120+14)*W +: W] = pb[(p*120+71)*W +: W];
      ns[(p*120+50)*NB +: NB] = sq[(p*120+72)*NB +: NB];
      na_[(p*120+50)*W +: W] = pa[(p*120+72)*W +: W];
      nb_[(p*120+50)*W +: W] = pb[(p*120+72)*W +: W];
      ns[(p*120+13)*NB +: NB] = sq[(p*120+73)*NB +: NB];
      na_[(p*120+13)*W +: W] = pa[(p*120+73)*W +: W];
      nb_[(p*120+13)*W +: W] = pb[(p*120+73)*W +: W];
      ns[(p*120+33)*NB +: NB] = sq[(p*120+74)*NB +: NB];
      na_[(p*120+33)*W +: W] = pa[(p*120+74)*W +: W];
      nb_[(p*120+33)*W +: W] = pb[(p*120+74)*W +: W];
      ns[(p*120+73)*NB +: NB] = sq[(p*120+75)*NB +: NB];
      na_[(p*120+73)*W +: W] = pa[(p*120+75)*W +: W];
      nb_[(p*120+73)*W +: W] = pb[(p*120+75)*W +: W];
      ns[(p*120+72)*NB +: NB] = sq[(p*120+76)*NB +: NB];
      na_[(p*120+72)*W +: W] = pa[(p*120+76)*W +: W];
      nb_[(p*120+72)*W +: W] = pb[(p*120+76)*W +: W];
      ns[(p*120+85)*NB +: NB] = sq[(p*120+77)*NB +: NB];
      na_[(p*120+85)*W +: W] = pa[(p*120+77)*W +: W];
      nb_[(p*120+85)*W +: W] = pb[(p*120+77)*W +: W];
      ns[(p*120+26)*NB +: NB] = sq[(p*120+78)*NB +: NB];
      na_[(p*120+26)*W +: W] = pa[(p*120+78)*W +: W];
      nb_[(p*120+26)*W +: W] = pb[(p*120+78)*W +: W];
      ns[(p*120+63)*NB +: NB] = sq[(p*120+79)*NB +: NB];
      na_[(p*120+63)*W +: W] = pa[(p*120+79)*W +: W];
      nb_[(p*120+63)*W +: W] = pb[(p*120+79)*W +: W];
      ns[(p*120+24)*NB +: NB] = sq[(p*120+80)*NB +: NB];
      na_[(p*120+24)*W +: W] = pa[(p*120+80)*W +: W];
      nb_[(p*120+24)*W +: W] = pb[(p*120+80)*W +: W];
      ns[(p*120+62)*NB +: NB] = sq[(p*120+81)*NB +: NB];
      na_[(p*120+62)*W +: W] = pa[(p*120+81)*W +: W];
      nb_[(p*120+62)*W +: W] = pb[(p*120+81)*W +: W];
      ns[(p*120+23)*NB +: NB] = sq[(p*120+82)*NB +: NB];
      na_[(p*120+23)*W +: W] = pa[(p*120+82)*W +: W];
      nb_[(p*120+23)*W +: W] = pb[(p*120+82)*W +: W];
      ns[(p*120+58)*NB +: NB] = sq[(p*120+83)*NB +: NB];
      na_[(p*120+58)*W +: W] = pa[(p*120+83)*W +: W];
      nb_[(p*120+58)*W +: W] = pb[(p*120+83)*W +: W];
      ns[(p*120+2)*NB +: NB] = sq[(p*120+84)*NB +: NB];
      na_[(p*120+2)*W +: W] = pa[(p*120+84)*W +: W];
      nb_[(p*120+2)*W +: W] = pb[(p*120+84)*W +: W];
      ns[(p*120+16)*NB +: NB] = sq[(p*120+85)*NB +: NB];
      na_[(p*120+16)*W +: W] = pa[(p*120+85)*W +: W];
      nb_[(p*120+16)*W +: W] = pb[(p*120+85)*W +: W];
      ns[(p*120+15)*NB +: NB] = sq[(p*120+86)*NB +: NB];
      na_[(p*120+15)*W +: W] = pa[(p*120+86)*W +: W];
      nb_[(p*120+15)*W +: W] = pb[(p*120+86)*W +: W];
      ns[(((p+1)%NP)*120+74)*NB +: NB] = sq[(p*120+87)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+74)*W +: W] = pa[(p*120+87)*W +: W];
      nb_[(((p+1)%NP)*120+74)*W +: W] = pa[(p*120+87)*W +: W] - pb[(p*120+87)*W +: W];
      xo[p*12+9] = 1'b0;  // ovf detector OFF by default -- see note
      ns[(p*120+44)*NB +: NB] = sq[(p*120+88)*NB +: NB];
      na_[(p*120+44)*W +: W] = pa[(p*120+88)*W +: W];
      nb_[(p*120+44)*W +: W] = pb[(p*120+88)*W +: W];
      ns[(p*120+71)*NB +: NB] = sq[(p*120+89)*NB +: NB];
      na_[(p*120+71)*W +: W] = pa[(p*120+89)*W +: W];
      nb_[(p*120+71)*W +: W] = pb[(p*120+89)*W +: W];
      ns[(p*120+30)*NB +: NB] = sq[(p*120+90)*NB +: NB];
      na_[(p*120+30)*W +: W] = pa[(p*120+90)*W +: W];
      nb_[(p*120+30)*W +: W] = pb[(p*120+90)*W +: W];
      ns[(p*120+70)*NB +: NB] = sq[(p*120+91)*NB +: NB];
      na_[(p*120+70)*W +: W] = pa[(p*120+91)*W +: W];
      nb_[(p*120+70)*W +: W] = pb[(p*120+91)*W +: W];
      ns[(p*120+29)*NB +: NB] = sq[(p*120+92)*NB +: NB];
      na_[(p*120+29)*W +: W] = pa[(p*120+92)*W +: W];
      nb_[(p*120+29)*W +: W] = pb[(p*120+92)*W +: W];
      ns[(p*120+42)*NB +: NB] = sq[(p*120+93)*NB +: NB];
      na_[(p*120+42)*W +: W] = pa[(p*120+93)*W +: W];
      nb_[(p*120+42)*W +: W] = pb[(p*120+93)*W +: W];
      ns[(p*120+41)*NB +: NB] = sq[(p*120+94)*NB +: NB];
      na_[(p*120+41)*W +: W] = pa[(p*120+94)*W +: W];
      nb_[(p*120+41)*W +: W] = pb[(p*120+94)*W +: W];
      ns[(p*120+67)*NB +: NB] = sq[(p*120+95)*NB +: NB];
      na_[(p*120+67)*W +: W] = pa[(p*120+95)*W +: W];
      nb_[(p*120+67)*W +: W] = pb[(p*120+95)*W +: W];
      ns[(p*120+8)*NB +: NB] = sq[(p*120+96)*NB +: NB];
      na_[(p*120+8)*W +: W] = pa[(p*120+96)*W +: W];
      nb_[(p*120+8)*W +: W] = pb[(p*120+96)*W +: W];
      ns[(p*120+66)*NB +: NB] = sq[(p*120+97)*NB +: NB];
      na_[(p*120+66)*W +: W] = pa[(p*120+97)*W +: W];
      nb_[(p*120+66)*W +: W] = pb[(p*120+97)*W +: W];
      ns[(p*120+7)*NB +: NB] = sq[(p*120+98)*NB +: NB];
      na_[(p*120+7)*W +: W] = pa[(p*120+98)*W +: W];
      nb_[(p*120+7)*W +: W] = pb[(p*120+98)*W +: W];
      ns[(p*120+22)*NB +: NB] = sq[(p*120+99)*NB +: NB];
      na_[(p*120+22)*W +: W] = pa[(p*120+99)*W +: W];
      nb_[(p*120+22)*W +: W] = pb[(p*120+99)*W +: W];
      ns[(p*120+21)*NB +: NB] = sq[(p*120+100)*NB +: NB];
      na_[(p*120+21)*W +: W] = pa[(p*120+100)*W +: W];
      nb_[(p*120+21)*W +: W] = pb[(p*120+100)*W +: W];
      ns[(p*120+38)*NB +: NB] = sq[(p*120+101)*NB +: NB];
      na_[(p*120+38)*W +: W] = pa[(p*120+101)*W +: W];
      nb_[(p*120+38)*W +: W] = pb[(p*120+101)*W +: W];
      ns[(p*120+4)*NB +: NB] = sq[(p*120+102)*NB +: NB];
      na_[(p*120+4)*W +: W] = pa[(p*120+102)*W +: W];
      nb_[(p*120+4)*W +: W] = pb[(p*120+102)*W +: W];
      ns[(p*120+37)*NB +: NB] = sq[(p*120+103)*NB +: NB];
      na_[(p*120+37)*W +: W] = pa[(p*120+103)*W +: W];
      nb_[(p*120+37)*W +: W] = pb[(p*120+103)*W +: W];
      ns[(p*120+3)*NB +: NB] = sq[(p*120+104)*NB +: NB];
      na_[(p*120+3)*W +: W] = pa[(p*120+104)*W +: W];
      nb_[(p*120+3)*W +: W] = pb[(p*120+104)*W +: W];
      ns[(p*120+19)*NB +: NB] = sq[(p*120+105)*NB +: NB];
      na_[(p*120+19)*W +: W] = pa[(p*120+105)*W +: W];
      nb_[(p*120+19)*W +: W] = pb[(p*120+105)*W +: W];
      ns[(((p+1)%NP)*120+1)*NB +: NB] = sq[(p*120+106)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+1)*W +: W] = pa[(p*120+106)*W +: W];
      nb_[(((p+1)%NP)*120+1)*W +: W] = pa[(p*120+106)*W +: W] - pb[(p*120+106)*W +: W];
      xo[p*12+10] = 1'b0;  // ovf detector OFF by default -- see note
      ns[(p*120+32)*NB +: NB] = sq[(p*120+107)*NB +: NB];
      na_[(p*120+32)*W +: W] = pa[(p*120+107)*W +: W];
      nb_[(p*120+32)*W +: W] = pb[(p*120+107)*W +: W];
      ns[(p*120+31)*NB +: NB] = sq[(p*120+108)*NB +: NB];
      na_[(p*120+31)*W +: W] = pa[(p*120+108)*W +: W];
      nb_[(p*120+31)*W +: W] = pb[(p*120+108)*W +: W];
      ns[(p*120+43)*NB +: NB] = sq[(p*120+109)*NB +: NB];
      na_[(p*120+43)*W +: W] = pa[(p*120+109)*W +: W];
      nb_[(p*120+43)*W +: W] = pb[(p*120+109)*W +: W];
      ns[(p*120+12)*NB +: NB] = sq[(p*120+110)*NB +: NB];
      na_[(p*120+12)*W +: W] = pa[(p*120+110)*W +: W];
      nb_[(p*120+12)*W +: W] = pb[(p*120+110)*W +: W];
      ns[(p*120+28)*NB +: NB] = sq[(p*120+111)*NB +: NB];
      na_[(p*120+28)*W +: W] = pa[(p*120+111)*W +: W];
      nb_[(p*120+28)*W +: W] = pb[(p*120+111)*W +: W];
      ns[(p*120+10)*NB +: NB] = sq[(p*120+112)*NB +: NB];
      na_[(p*120+10)*W +: W] = pa[(p*120+112)*W +: W];
      nb_[(p*120+10)*W +: W] = pb[(p*120+112)*W +: W];
      ns[(p*120+27)*NB +: NB] = sq[(p*120+113)*NB +: NB];
      na_[(p*120+27)*W +: W] = pa[(p*120+113)*W +: W];
      nb_[(p*120+27)*W +: W] = pb[(p*120+113)*W +: W];
      ns[(p*120+9)*NB +: NB] = sq[(p*120+114)*NB +: NB];
      na_[(p*120+9)*W +: W] = pa[(p*120+114)*W +: W];
      nb_[(p*120+9)*W +: W] = pb[(p*120+114)*W +: W];
      ns[(p*120+25)*NB +: NB] = sq[(p*120+115)*NB +: NB];
      na_[(p*120+25)*W +: W] = pa[(p*120+115)*W +: W];
      nb_[(p*120+25)*W +: W] = pb[(p*120+115)*W +: W];
      ns[(p*120+0)*NB +: NB] = sq[(p*120+116)*NB +: NB];
      na_[(p*120+0)*W +: W] = pa[(p*120+116)*W +: W];
      nb_[(p*120+0)*W +: W] = pb[(p*120+116)*W +: W];
      ns[(p*120+6)*NB +: NB] = sq[(p*120+117)*NB +: NB];
      na_[(p*120+6)*W +: W] = pa[(p*120+117)*W +: W];
      nb_[(p*120+6)*W +: W] = pb[(p*120+117)*W +: W];
      ns[(p*120+5)*NB +: NB] = sq[(p*120+118)*NB +: NB];
      na_[(p*120+5)*W +: W] = pa[(p*120+118)*W +: W];
      nb_[(p*120+5)*W +: W] = pb[(p*120+118)*W +: W];
      ns[(((p+1)%NP)*120+11)*NB +: NB] = sq[(p*120+119)*NB +: NB];
      // across(a,b) = (a, a-b) in the conj-then-phi^2 form, one subtract
      na_[(((p+1)%NP)*120+11)*W +: W] = pa[(p*120+119)*W +: W];
      nb_[(((p+1)%NP)*120+11)*W +: W] = pa[(p*120+119)*W +: W] - pb[(p*120+119)*W +: W];
      xo[p*12+11] = 1'b0;  // ovf detector OFF by default -- see note
    end
  end
  // ---- register, with a SINGLE fixed-position injection port ----
  localparam int INJ = 0;   // literal slot, plate 0
  always_ff @(posedge clk) begin
    if (enable) begin
      sq <= ns; pa <= na_; pb <= nb_;
      if (inj_en) begin
        pa[INJ*W +: W] <= inj_a;
        pb[INJ*W +: W] <= inj_b;
      end
    end
    ovf <= |xo;
  end
  // ---- FIXED taps. Literal indices: no decode. ----
  localparam int TAPN = 45;  // an Re=0 node, literal
  assign tap_label = sq[TAPN*NB +: NB];
  assign tap_a     = pa[TAPN*W +: W];
  assign tap_b     = pb[TAPN*W +: W];
endmodule
