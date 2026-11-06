`timescale 1ns/1ps
// native216 -- HIERARCHICAL 6x6x6, four coresident seams, string quaternions by POINTER.
// Generated. FLAT is a known wall: 25,920 computed index expressions must each be
// unrolled and folded, and it stalls past elaboration (10+ min, killed). ring216_sp3
// synthesises in ~4 min because it is 6 instances of 6 instances of a 720-node cell.
// Seams: SEAM1 plate+1 / SEAM2 cell+1 (the 6x6x6 tower) are internal to cell/ring;
//        SEAM3 block+3 / SEAM4 block+1 (the 6x36 nesting) cross at the TOP via ports.
// A seam is only a destination index -- measured 0 LUT / 0 FF at three levels.
// Expect 0 DSP, 0 F7/F8.
`default_nettype none
module n216_cell6 #(parameter int NB=7, parameter bit EN666=1) (
  input  var logic clk, rst, load, go,
  input  var logic inj_en, input var logic [6:0] inj_val, input var logic [1:0] inj_loop,
  input  var logic is_inj_cell,
  output var logic [83:0] s2_o, input var logic [83:0] s2_i,
  output var logic [83:0] s3_o, input var logic [83:0] s3_i,
  output var logic [83:0] s4_o, input var logic [83:0] s4_i,
  output var logic [NB-1:0] t0,t1,t2,t3);
  localparam int NPL=6, N=NPL*120;
  logic [N*NB-1:0] sq, ns;
  integer p;
  always_comb begin
    ns='0;
    for (p=0;p<NPL;p=p+1) begin
      ns[((EN666?((p+1)%NPL):p)*120+108)*NB +: NB] = sq[(p*120+0)*NB +: NB];
      ns[(p*120+110)*NB +: NB] = sq[(p*120+5)*NB +: NB];
      ns[(p*120+92)*NB +: NB] = sq[(p*120+6)*NB +: NB];
      ns[(p*120+109)*NB +: NB] = sq[(p*120+7)*NB +: NB];
      ns[(p*120+107)*NB +: NB] = sq[(p*120+9)*NB +: NB];
      ns[((EN666?((p+1)%NPL):p)*120+118)*NB +: NB] = sq[(p*120+13)*NB +: NB];
      ns[(p*120+100)*NB +: NB] = sq[(p*120+14)*NB +: NB];
      ns[(p*120+116)*NB +: NB] = sq[(p*120+15)*NB +: NB];
      ns[(p*120+82)*NB +: NB] = sq[(p*120+16)*NB +: NB];
      ns[(p*120+115)*NB +: NB] = sq[(p*120+17)*NB +: NB];
      ns[(p*120+81)*NB +: NB] = sq[(p*120+18)*NB +: NB];
      ns[(p*120+98)*NB +: NB] = sq[(p*120+19)*NB +: NB];
      ns[(p*120+97)*NB +: NB] = sq[(p*120+20)*NB +: NB];
      ns[(p*120+112)*NB +: NB] = sq[(p*120+21)*NB +: NB];
      ns[(p*120+53)*NB +: NB] = sq[(p*120+22)*NB +: NB];
      ns[(p*120+111)*NB +: NB] = sq[(p*120+23)*NB +: NB];
      ns[(p*120+52)*NB +: NB] = sq[(p*120+24)*NB +: NB];
      ns[(p*120+78)*NB +: NB] = sq[(p*120+25)*NB +: NB];
      ns[(p*120+77)*NB +: NB] = sq[(p*120+26)*NB +: NB];
      ns[(p*120+90)*NB +: NB] = sq[(p*120+27)*NB +: NB];
      ns[(p*120+49)*NB +: NB] = sq[(p*120+28)*NB +: NB];
      ns[(p*120+89)*NB +: NB] = sq[(p*120+29)*NB +: NB];
      ns[(p*120+48)*NB +: NB] = sq[(p*120+30)*NB +: NB];
      ns[(p*120+75)*NB +: NB] = sq[(p*120+31)*NB +: NB];
      ns[((EN666?((p+1)%NPL):p)*120+45)*NB +: NB] = sq[(p*120+32)*NB +: NB];
      ns[(p*120+104)*NB +: NB] = sq[(p*120+33)*NB +: NB];
      ns[(p*120+117)*NB +: NB] = sq[(p*120+35)*NB +: NB];
      ns[(p*120+61)*NB +: NB] = sq[(p*120+36)*NB +: NB];
      ns[(p*120+57)*NB +: NB] = sq[(p*120+38)*NB +: NB];
      ns[(p*120+47)*NB +: NB] = sq[(p*120+43)*NB +: NB];
      ns[(p*120+46)*NB +: NB] = sq[(p*120+44)*NB +: NB];
      ns[(p*120+69)*NB +: NB] = sq[(p*120+47)*NB +: NB];
      ns[(p*120+68)*NB +: NB] = sq[(p*120+49)*NB +: NB];
      ns[(p*120+84)*NB +: NB] = sq[(p*120+50)*NB +: NB];
      ns[(p*120+65)*NB +: NB] = sq[(p*120+51)*NB +: NB];
      ns[(p*120+83)*NB +: NB] = sq[(p*120+52)*NB +: NB];
      ns[(p*120+64)*NB +: NB] = sq[(p*120+53)*NB +: NB];
      ns[(p*120+102)*NB +: NB] = sq[(p*120+54)*NB +: NB];
      ns[((EN666?((p+1)%NPL):p)*120+40)*NB +: NB] = sq[(p*120+55)*NB +: NB];
      ns[(p*120+101)*NB +: NB] = sq[(p*120+56)*NB +: NB];
      ns[((EN666?((p+1)%NPL):p)*120+39)*NB +: NB] = sq[(p*120+57)*NB +: NB];
      ns[((EN666?((p+1)%NPL):p)*120+60)*NB +: NB] = sq[(p*120+58)*NB +: NB];
      ns[((EN666?((p+1)%NPL):p)*120+59)*NB +: NB] = sq[(p*120+61)*NB +: NB];
      ns[((EN666?((p+1)%NPL):p)*120+80)*NB +: NB] = sq[(p*120+62)*NB +: NB];
      ns[(p*120+18)*NB +: NB] = sq[(p*120+63)*NB +: NB];
      ns[((EN666?((p+1)%NPL):p)*120+79)*NB +: NB] = sq[(p*120+64)*NB +: NB];
      ns[(p*120+17)*NB +: NB] = sq[(p*120+65)*NB +: NB];
      ns[(p*120+55)*NB +: NB] = sq[(p*120+66)*NB +: NB];
      ns[(p*120+36)*NB +: NB] = sq[(p*120+67)*NB +: NB];
      ns[(p*120+54)*NB +: NB] = sq[(p*120+68)*NB +: NB];
      ns[(p*120+35)*NB +: NB] = sq[(p*120+69)*NB +: NB];
      ns[(p*120+50)*NB +: NB] = sq[(p*120+72)*NB +: NB];
      ns[(p*120+73)*NB +: NB] = sq[(p*120+75)*NB +: NB];
      ns[(p*120+72)*NB +: NB] = sq[(p*120+76)*NB +: NB];
      ns[(p*120+85)*NB +: NB] = sq[(p*120+77)*NB +: NB];
      ns[(p*120+26)*NB +: NB] = sq[(p*120+78)*NB +: NB];
      ns[(p*120+62)*NB +: NB] = sq[(p*120+81)*NB +: NB];
      ns[(p*120+23)*NB +: NB] = sq[(p*120+82)*NB +: NB];
      ns[(p*120+58)*NB +: NB] = sq[(p*120+83)*NB +: NB];
      ns[(p*120+2)*NB +: NB] = sq[(p*120+84)*NB +: NB];
      ns[(p*120+16)*NB +: NB] = sq[(p*120+85)*NB +: NB];
      ns[(p*120+15)*NB +: NB] = sq[(p*120+86)*NB +: NB];
      ns[((EN666?((p+1)%NPL):p)*120+74)*NB +: NB] = sq[(p*120+87)*NB +: NB];
      ns[(p*120+44)*NB +: NB] = sq[(p*120+88)*NB +: NB];
      ns[(p*120+71)*NB +: NB] = sq[(p*120+89)*NB +: NB];
      ns[(p*120+30)*NB +: NB] = sq[(p*120+90)*NB +: NB];
      ns[(p*120+29)*NB +: NB] = sq[(p*120+92)*NB +: NB];
      ns[(p*120+67)*NB +: NB] = sq[(p*120+95)*NB +: NB];
      ns[(p*120+66)*NB +: NB] = sq[(p*120+97)*NB +: NB];
      ns[(p*120+7)*NB +: NB] = sq[(p*120+98)*NB +: NB];
      ns[(p*120+22)*NB +: NB] = sq[(p*120+99)*NB +: NB];
      ns[(p*120+21)*NB +: NB] = sq[(p*120+100)*NB +: NB];
      ns[(p*120+38)*NB +: NB] = sq[(p*120+101)*NB +: NB];
      ns[(p*120+4)*NB +: NB] = sq[(p*120+102)*NB +: NB];
      ns[(p*120+3)*NB +: NB] = sq[(p*120+104)*NB +: NB];
      ns[(p*120+19)*NB +: NB] = sq[(p*120+105)*NB +: NB];
      ns[((EN666?((p+1)%NPL):p)*120+1)*NB +: NB] = sq[(p*120+106)*NB +: NB];
      ns[(p*120+12)*NB +: NB] = sq[(p*120+110)*NB +: NB];
      ns[(p*120+28)*NB +: NB] = sq[(p*120+111)*NB +: NB];
      ns[(p*120+10)*NB +: NB] = sq[(p*120+112)*NB +: NB];
      ns[(p*120+27)*NB +: NB] = sq[(p*120+113)*NB +: NB];
      ns[(p*120+9)*NB +: NB] = sq[(p*120+114)*NB +: NB];
      ns[(p*120+25)*NB +: NB] = sq[(p*120+115)*NB +: NB];
      ns[((EN666?((p+1)%NPL):p)*120+11)*NB +: NB] = sq[(p*120+119)*NB +: NB];
    end
  end
  assign s2_o[0*NB +: NB] = sq[(0*120+1)*NB +: NB];
  assign s2_o[1*NB +: NB] = sq[(0*120+11)*NB +: NB];
  assign s2_o[2*NB +: NB] = sq[(0*120+39)*NB +: NB];
  assign s2_o[3*NB +: NB] = sq[(0*120+40)*NB +: NB];
  assign s2_o[4*NB +: NB] = sq[(0*120+45)*NB +: NB];
  assign s2_o[5*NB +: NB] = sq[(0*120+59)*NB +: NB];
  assign s2_o[6*NB +: NB] = sq[(0*120+60)*NB +: NB];
  assign s2_o[7*NB +: NB] = sq[(0*120+74)*NB +: NB];
  assign s2_o[8*NB +: NB] = sq[(0*120+79)*NB +: NB];
  assign s2_o[9*NB +: NB] = sq[(0*120+80)*NB +: NB];
  assign s2_o[10*NB +: NB] = sq[(0*120+108)*NB +: NB];
  assign s2_o[11*NB +: NB] = sq[(0*120+118)*NB +: NB];
  assign s3_o[0*NB +: NB] = sq[(0*120+2)*NB +: NB];
  assign s3_o[1*NB +: NB] = sq[(0*120+3)*NB +: NB];
  assign s3_o[2*NB +: NB] = sq[(0*120+10)*NB +: NB];
  assign s3_o[3*NB +: NB] = sq[(0*120+12)*NB +: NB];
  assign s3_o[4*NB +: NB] = sq[(0*120+46)*NB +: NB];
  assign s3_o[5*NB +: NB] = sq[(0*120+48)*NB +: NB];
  assign s3_o[6*NB +: NB] = sq[(0*120+71)*NB +: NB];
  assign s3_o[7*NB +: NB] = sq[(0*120+73)*NB +: NB];
  assign s3_o[8*NB +: NB] = sq[(0*120+107)*NB +: NB];
  assign s3_o[9*NB +: NB] = sq[(0*120+109)*NB +: NB];
  assign s3_o[10*NB +: NB] = sq[(0*120+116)*NB +: NB];
  assign s3_o[11*NB +: NB] = sq[(0*120+117)*NB +: NB];
  assign s4_o[0*NB +: NB] = sq[(0*120+4)*NB +: NB];
  assign s4_o[1*NB +: NB] = sq[(0*120+8)*NB +: NB];
  assign s4_o[2*NB +: NB] = sq[(0*120+34)*NB +: NB];
  assign s4_o[3*NB +: NB] = sq[(0*120+37)*NB +: NB];
  assign s4_o[4*NB +: NB] = sq[(0*120+41)*NB +: NB];
  assign s4_o[5*NB +: NB] = sq[(0*120+42)*NB +: NB];
  assign s4_o[6*NB +: NB] = sq[(0*120+70)*NB +: NB];
  assign s4_o[7*NB +: NB] = sq[(0*120+91)*NB +: NB];
  assign s4_o[8*NB +: NB] = sq[(0*120+93)*NB +: NB];
  assign s4_o[9*NB +: NB] = sq[(0*120+94)*NB +: NB];
  assign s4_o[10*NB +: NB] = sq[(0*120+96)*NB +: NB];
  assign s4_o[11*NB +: NB] = sq[(0*120+103)*NB +: NB];
  genvar gp,gk;
  generate for (gp=0;gp<NPL;gp=gp+1) begin: pl_
    for (gk=0;gk<120;gk=gk+1) begin: nd_
      localparam logic [NB-1:0] SEED = gk[NB-1:0];
      wire hit = inj_en && is_inj_cell && (gp==0) && ((gk==0 && inj_loop==0) || (gk==2 && inj_loop==1) || (gk==4 && inj_loop==2) || (gk==18 && inj_loop==3));
      wire sin;  wire [NB-1:0] sinv;
      assign sin  = 1'b0; assign sinv = '0;
      always_ff @(posedge clk) begin
        if (rst||load) sq[(gp*120+gk)*NB +: NB] <= SEED;
        else if (hit)  sq[(gp*120+gk)*NB +: NB] <= inj_val;
        else if (go)   sq[(gp*120+gk)*NB +: NB] <= ns[(gp*120+gk)*NB +: NB];
      end
    end
  end endgenerate
  assign t0 = sq[0*NB +: NB];
  assign t1 = sq[2*NB +: NB];
  assign t2 = sq[4*NB +: NB];
  assign t3 = sq[18*NB +: NB];
endmodule
module n216_ring36 #(parameter int NB=7, parameter bit EN666=1) (
  input  var logic clk, rst, load, go,
  input  var logic inj_en, input var logic [6:0] inj_val, input var logic [1:0] inj_loop,
  input  var logic is_inj_ring,
  output var logic [83:0] s3_o, input var logic [83:0] s3_i,
  output var logic [83:0] s4_o, input var logic [83:0] s4_i,
  output var logic [NB-1:0] t0,t1,t2,t3);
  localparam int NC=6, SW2=12*NB, SW3=12*NB, SW4=12*NB;
  logic [SW2-1:0] c2o [0:NC-1];
  logic [SW3-1:0] c3o [0:NC-1];
  logic [SW4-1:0] c4o [0:NC-1];
  logic [NB-1:0] ct0[0:NC-1], ct1[0:NC-1], ct2[0:NC-1], ct3[0:NC-1];
  genvar c;
  generate for (c=0;c<NC;c=c+1) begin: cl
    n216_cell6 #(.NB(NB),.EN666(EN666)) u (
      .clk(clk),.rst(rst),.load(load),.go(go),
      .inj_en(inj_en),.inj_val(inj_val),.inj_loop(inj_loop),.is_inj_cell(is_inj_ring && (c==0)),
      .s2_o(c2o[c]), .s2_i(EN666 ? c2o[(c+NC-1)%NC] : c2o[c]),
      .s3_o(c3o[c]), .s3_i(c3o[c]),
      .s4_o(c4o[c]), .s4_i(c4o[c]),
      .t0(ct0[c]),.t1(ct1[c]),.t2(ct2[c]),.t3(ct3[c]));
  end endgenerate
  assign s3_o = c3o[0]; assign s4_o = c4o[0];
  assign t0=ct0[0]; assign t1=ct1[0]; assign t2=ct2[0]; assign t3=ct3[0];
endmodule
module native216 #(parameter int NB=7, parameter bit EN_666=1, parameter bit EN_636=1) (
  input  var logic clk, rst, go,
  input  var logic inj_en, input var logic [6:0] inj_val, input var logic [1:0] inj_loop,
  output var logic [15:0] chk, output var logic done,
  output var logic [NB-1:0] tap0,tap1,tap2,tap3);
  localparam int NBK=6, SW=12*NB;
  logic loaded=1'b0; logic load=1'b0;
  always_ff @(posedge clk) begin
    if (rst) begin loaded<=1'b0; load<=1'b1; end
    else if (!loaded) begin load<=1'b1; loaded<=1'b1; end
    else load<=1'b0;
  end
  logic [SW-1:0] b3o [0:NBK-1];
  logic [SW-1:0] b4o [0:NBK-1];
  logic [NB-1:0] bt0[0:NBK-1],bt1[0:NBK-1],bt2[0:NBK-1],bt3[0:NBK-1];
  genvar b;
  generate for (b=0;b<NBK;b=b+1) begin: bk
    n216_ring36 #(.NB(NB),.EN666(EN_666)) u (
      .clk(clk),.rst(rst),.load(load),.go(go),
      .inj_en(inj_en),.inj_val(inj_val),.inj_loop(inj_loop),.is_inj_ring(b==0),
      .s3_o(b3o[b]), .s3_i(EN_636 ? b3o[(b+NBK-3)%NBK] : b3o[b]),
      .s4_o(b4o[b]), .s4_i(EN_636 ? b4o[(b+NBK-1)%NBK] : b4o[b]),
      .t0(bt0[b]),.t1(bt1[b]),.t2(bt2[b]),.t3(bt3[b]));
  end endgenerate
  assign tap0=bt0[0]; assign tap1=bt1[0]; assign tap2=bt2[0]; assign tap3=bt3[0];
  // SEQUENTIAL reduction over the four taps (September fix 1: no wide cone)
  logic [7:0] sc;
  always_ff @(posedge clk) begin
    if (rst) begin chk<='0; done<=1'b0; sc<='0; end
    else if (go) begin
      chk <= chk ^ {9'd0, tap0} ^ {9'd0, tap1} ^ {9'd0, tap2} ^ {9'd0, tap3} ^ {8'd0, sc};
      sc  <= sc + 8'd1;
      if (sc==8'd29) done<=1'b1;
    end
  end
endmodule
