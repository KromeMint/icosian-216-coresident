`timescale 1ns/1ps
// ============================================================================
// native216 -- 216 plates. FOUR CORESIDENT SEAMS. 0 DSP. 0 ADDRESS DECODE.
//
// INFORMATION = STRING QUATERNION BY POINTER, at no per-node cost: the 7-bit
//   label at each node IS the index of one of the 120 unit icosians in
//   machine_init.hex -- ONE SHARED 120x9-word ROM, not a copy per node. Moving
//   the label IS exact Z[phi] quaternion multiplication by C. 0 LUT = group closure.
//
// SEAMS, four disjoint slot sets each on its OWN carrier loop, all live together:
//   SEAM1 plate+1  [0, 13, 32, 55, 57, 58, 61, 62, 64, 87, 106, 119]
//   SEAM2 cell+1   [1, 11, 39, 40, 45, 59, 60, 74, 79, 80, 108, 118]
//   SEAM3 block+3  [2, 3, 10, 12, 46, 48, 71, 73, 107, 109, 116, 117]
//   SEAM4 obj+1    [4, 8, 34, 37, 41, 42, 70, 91, 93, 94, 96, 103]
//   SEAM1+2 are the 6x6x6 tower; SEAM3+4 are the 6x36 nesting. Disjoint => both
//   wired at once for 0 LUT (cell36 vs cell36s3: digit-identical through opt_design).
//
// INJECTION: FOUR FIXED PORTS, one per carrier loop, at plate 0.
//   slots [0, 2, 4, 18] -- literal indices, so FOUR comparators total, not 25,920.
//   A full (plate,slot) decode would be ~104k LUT = 88% of the part. 'Inject rides
//   a port, not an address'; and one injection is readable at every node of its
//   orbit by choosing the LAG.
//
// READOUT: XOR-index CHECKSUM, sequential, one node/cycle. No reference arm
//   (that would be another 181,440 FF) and no N:1 read mux. The clean permutation
//   state gives a FIXED checksum; any imbalance changes it.
//
// FROM THE SEPTEMBER 72-PLATE SILICON BUILD (sieve72_core.sv), all four carried:
//   1. SEQUENTIAL reduction -- a combinational accumulate over N cells is a ripple
//      cone that detonated Cross-Boundary & Area Optimization (>9 h stall, Sept).
//   2. RESET-INDEPENDENT POWER-UP ONE-SHOT -- the PL reset does not pulse after the
//      bitstream is programmed; a reset-only load leaves cells at power-up values.
//   3. SELF-SEED from a baked slot, no N:1 seed mux.
//   4. Popcount/checksum readout, no N:1 read mux.
// Expect 0 DSP and 0 F7/F8. Nonzero means the build is wrong.
// ============================================================================
`default_nettype none
module native216 #(parameter int NB=7, parameter int NPL=6, parameter int NC=6, parameter int NBK=6,
                   parameter bit EN_666 = 1'b1,    // SEAM1+2 : the 6x6x6 tower
                   parameter bit EN_636 = 1'b1)    // SEAM3+4 : the 6x36 nesting
  (input  var logic clk, rst, go,
   input  var logic       inj_en,
   input  var logic [1:0] inj_loop,       // which of the four fixed ports
   input  var logic [6:0] inj_val,
   output var logic [15:0] chk,
   output var logic        done,
   output var logic [NB-1:0] tap0, tap1, tap2, tap3);
  localparam int NP = NPL*NC*NBK;
  localparam int N  = NP*120;
  logic [N*NB-1:0] sq, ns;
  logic loaded = 1'b0; logic load = 1'b0;
  always_ff @(posedge clk) begin
    if (rst)          begin loaded <= 1'b0; load <= 1'b1; end
    else if (!loaded) begin load <= 1'b1; loaded <= 1'b1; end
    else                    load <= 1'b0;
  end
  integer p;
  always_comb begin
    ns = '0;
    for (p=0; p<NP; p=p+1) begin
      automatic int pl = p % NPL;
      automatic int ce = (p / NPL) % NC;
      automatic int bk = p / (NPL*NC);
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+108)*NB +: NB] = sq[(p*120+0)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+114)*NB +: NB] = sq[(p*120+1)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+113)*NB +: NB] = sq[(p*120+2)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+119)*NB +: NB] = sq[(p*120+3)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+94)*NB +: NB] = sq[(p*120+4)*NB +: NB];
      ns[((p)*120+110)*NB +: NB] = sq[(p*120+5)*NB +: NB];
      ns[((p)*120+92)*NB +: NB] = sq[(p*120+6)*NB +: NB];
      ns[((p)*120+109)*NB +: NB] = sq[(p*120+7)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+91)*NB +: NB] = sq[(p*120+8)*NB +: NB];
      ns[((p)*120+107)*NB +: NB] = sq[(p*120+9)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+76)*NB +: NB] = sq[(p*120+10)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+88)*NB +: NB] = sq[(p*120+11)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+87)*NB +: NB] = sq[(p*120+12)*NB +: NB];
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+118)*NB +: NB] = sq[(p*120+13)*NB +: NB];
      ns[((p)*120+100)*NB +: NB] = sq[(p*120+14)*NB +: NB];
      ns[((p)*120+116)*NB +: NB] = sq[(p*120+15)*NB +: NB];
      ns[((p)*120+82)*NB +: NB] = sq[(p*120+16)*NB +: NB];
      ns[((p)*120+115)*NB +: NB] = sq[(p*120+17)*NB +: NB];
      ns[((p)*120+81)*NB +: NB] = sq[(p*120+18)*NB +: NB];
      ns[((p)*120+98)*NB +: NB] = sq[(p*120+19)*NB +: NB];
      ns[((p)*120+97)*NB +: NB] = sq[(p*120+20)*NB +: NB];
      ns[((p)*120+112)*NB +: NB] = sq[(p*120+21)*NB +: NB];
      ns[((p)*120+53)*NB +: NB] = sq[(p*120+22)*NB +: NB];
      ns[((p)*120+111)*NB +: NB] = sq[(p*120+23)*NB +: NB];
      ns[((p)*120+52)*NB +: NB] = sq[(p*120+24)*NB +: NB];
      ns[((p)*120+78)*NB +: NB] = sq[(p*120+25)*NB +: NB];
      ns[((p)*120+77)*NB +: NB] = sq[(p*120+26)*NB +: NB];
      ns[((p)*120+90)*NB +: NB] = sq[(p*120+27)*NB +: NB];
      ns[((p)*120+49)*NB +: NB] = sq[(p*120+28)*NB +: NB];
      ns[((p)*120+89)*NB +: NB] = sq[(p*120+29)*NB +: NB];
      ns[((p)*120+48)*NB +: NB] = sq[(p*120+30)*NB +: NB];
      ns[((p)*120+75)*NB +: NB] = sq[(p*120+31)*NB +: NB];
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+45)*NB +: NB] = sq[(p*120+32)*NB +: NB];
      ns[((p)*120+104)*NB +: NB] = sq[(p*120+33)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+103)*NB +: NB] = sq[(p*120+34)*NB +: NB];
      ns[((p)*120+117)*NB +: NB] = sq[(p*120+35)*NB +: NB];
      ns[((p)*120+61)*NB +: NB] = sq[(p*120+36)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+96)*NB +: NB] = sq[(p*120+37)*NB +: NB];
      ns[((p)*120+57)*NB +: NB] = sq[(p*120+38)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+95)*NB +: NB] = sq[(p*120+39)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+56)*NB +: NB] = sq[(p*120+40)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+93)*NB +: NB] = sq[(p*120+41)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+34)*NB +: NB] = sq[(p*120+42)*NB +: NB];
      ns[((p)*120+47)*NB +: NB] = sq[(p*120+43)*NB +: NB];
      ns[((p)*120+46)*NB +: NB] = sq[(p*120+44)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+86)*NB +: NB] = sq[(p*120+45)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+106)*NB +: NB] = sq[(p*120+46)*NB +: NB];
      ns[((p)*120+69)*NB +: NB] = sq[(p*120+47)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+105)*NB +: NB] = sq[(p*120+48)*NB +: NB];
      ns[((p)*120+68)*NB +: NB] = sq[(p*120+49)*NB +: NB];
      ns[((p)*120+84)*NB +: NB] = sq[(p*120+50)*NB +: NB];
      ns[((p)*120+65)*NB +: NB] = sq[(p*120+51)*NB +: NB];
      ns[((p)*120+83)*NB +: NB] = sq[(p*120+52)*NB +: NB];
      ns[((p)*120+64)*NB +: NB] = sq[(p*120+53)*NB +: NB];
      ns[((p)*120+102)*NB +: NB] = sq[(p*120+54)*NB +: NB];
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+40)*NB +: NB] = sq[(p*120+55)*NB +: NB];
      ns[((p)*120+101)*NB +: NB] = sq[(p*120+56)*NB +: NB];
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+39)*NB +: NB] = sq[(p*120+57)*NB +: NB];
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+60)*NB +: NB] = sq[(p*120+58)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+99)*NB +: NB] = sq[(p*120+59)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+20)*NB +: NB] = sq[(p*120+60)*NB +: NB];
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+59)*NB +: NB] = sq[(p*120+61)*NB +: NB];
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+80)*NB +: NB] = sq[(p*120+62)*NB +: NB];
      ns[((p)*120+18)*NB +: NB] = sq[(p*120+63)*NB +: NB];
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+79)*NB +: NB] = sq[(p*120+64)*NB +: NB];
      ns[((p)*120+17)*NB +: NB] = sq[(p*120+65)*NB +: NB];
      ns[((p)*120+55)*NB +: NB] = sq[(p*120+66)*NB +: NB];
      ns[((p)*120+36)*NB +: NB] = sq[(p*120+67)*NB +: NB];
      ns[((p)*120+54)*NB +: NB] = sq[(p*120+68)*NB +: NB];
      ns[((p)*120+35)*NB +: NB] = sq[(p*120+69)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+51)*NB +: NB] = sq[(p*120+70)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+14)*NB +: NB] = sq[(p*120+71)*NB +: NB];
      ns[((p)*120+50)*NB +: NB] = sq[(p*120+72)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+13)*NB +: NB] = sq[(p*120+73)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+33)*NB +: NB] = sq[(p*120+74)*NB +: NB];
      ns[((p)*120+73)*NB +: NB] = sq[(p*120+75)*NB +: NB];
      ns[((p)*120+72)*NB +: NB] = sq[(p*120+76)*NB +: NB];
      ns[((p)*120+85)*NB +: NB] = sq[(p*120+77)*NB +: NB];
      ns[((p)*120+26)*NB +: NB] = sq[(p*120+78)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+63)*NB +: NB] = sq[(p*120+79)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+24)*NB +: NB] = sq[(p*120+80)*NB +: NB];
      ns[((p)*120+62)*NB +: NB] = sq[(p*120+81)*NB +: NB];
      ns[((p)*120+23)*NB +: NB] = sq[(p*120+82)*NB +: NB];
      ns[((p)*120+58)*NB +: NB] = sq[(p*120+83)*NB +: NB];
      ns[((p)*120+2)*NB +: NB] = sq[(p*120+84)*NB +: NB];
      ns[((p)*120+16)*NB +: NB] = sq[(p*120+85)*NB +: NB];
      ns[((p)*120+15)*NB +: NB] = sq[(p*120+86)*NB +: NB];
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+74)*NB +: NB] = sq[(p*120+87)*NB +: NB];
      ns[((p)*120+44)*NB +: NB] = sq[(p*120+88)*NB +: NB];
      ns[((p)*120+71)*NB +: NB] = sq[(p*120+89)*NB +: NB];
      ns[((p)*120+30)*NB +: NB] = sq[(p*120+90)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+70)*NB +: NB] = sq[(p*120+91)*NB +: NB];
      ns[((p)*120+29)*NB +: NB] = sq[(p*120+92)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+42)*NB +: NB] = sq[(p*120+93)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+41)*NB +: NB] = sq[(p*120+94)*NB +: NB];
      ns[((p)*120+67)*NB +: NB] = sq[(p*120+95)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+8)*NB +: NB] = sq[(p*120+96)*NB +: NB];
      ns[((p)*120+66)*NB +: NB] = sq[(p*120+97)*NB +: NB];
      ns[((p)*120+7)*NB +: NB] = sq[(p*120+98)*NB +: NB];
      ns[((p)*120+22)*NB +: NB] = sq[(p*120+99)*NB +: NB];
      ns[((p)*120+21)*NB +: NB] = sq[(p*120+100)*NB +: NB];
      ns[((p)*120+38)*NB +: NB] = sq[(p*120+101)*NB +: NB];
      ns[((p)*120+4)*NB +: NB] = sq[(p*120+102)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+1)%NBK) : bk)*NPL*NC)*120+37)*NB +: NB] = sq[(p*120+103)*NB +: NB];
      ns[((p)*120+3)*NB +: NB] = sq[(p*120+104)*NB +: NB];
      ns[((p)*120+19)*NB +: NB] = sq[(p*120+105)*NB +: NB];
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+1)*NB +: NB] = sq[(p*120+106)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+32)*NB +: NB] = sq[(p*120+107)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+31)*NB +: NB] = sq[(p*120+108)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+43)*NB +: NB] = sq[(p*120+109)*NB +: NB];
      ns[((p)*120+12)*NB +: NB] = sq[(p*120+110)*NB +: NB];
      ns[((p)*120+28)*NB +: NB] = sq[(p*120+111)*NB +: NB];
      ns[((p)*120+10)*NB +: NB] = sq[(p*120+112)*NB +: NB];
      ns[((p)*120+27)*NB +: NB] = sq[(p*120+113)*NB +: NB];
      ns[((p)*120+9)*NB +: NB] = sq[(p*120+114)*NB +: NB];
      ns[((p)*120+25)*NB +: NB] = sq[(p*120+115)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+0)*NB +: NB] = sq[(p*120+116)*NB +: NB];
      ns[((pl + ce*NPL + (EN_636 ? ((bk+3)%NBK) : bk)*NPL*NC)*120+6)*NB +: NB] = sq[(p*120+117)*NB +: NB];
      ns[((pl + (EN_666 ? ((ce+1)%NC) : ce)*NPL + bk*NPL*NC)*120+5)*NB +: NB] = sq[(p*120+118)*NB +: NB];
      ns[(((EN_666 ? ((pl+1)%NPL) : pl) + ce*NPL + bk*NPL*NC)*120+11)*NB +: NB] = sq[(p*120+119)*NB +: NB];
    end
  end
  genvar gp, gk;
  generate for (gp=0; gp<NP; gp=gp+1) begin : pl_
    for (gk=0; gk<120; gk=gk+1) begin : nd_
      localparam logic [NB-1:0] SEED = gk[NB-1:0];
      localparam bit IS_INJ0 = (gp==0) && (gk==0);
      localparam bit IS_INJ1 = (gp==0) && (gk==2);
      localparam bit IS_INJ2 = (gp==0) && (gk==4);
      localparam bit IS_INJ3 = (gp==0) && (gk==18);
      wire hit = inj_en && ((IS_INJ0 && inj_loop==2'd0) || (IS_INJ1 && inj_loop==2'd1)
                         || (IS_INJ2 && inj_loop==2'd2) || (IS_INJ3 && inj_loop==2'd3));
      always_ff @(posedge clk) begin
        if (rst || load) sq[(gp*120+gk)*NB +: NB] <= SEED;
        else if (hit)    sq[(gp*120+gk)*NB +: NB] <= inj_val;
        else if (go)     sq[(gp*120+gk)*NB +: NB] <= ns[(gp*120+gk)*NB +: NB];
      end
    end
  end endgenerate
  typedef enum logic [1:0] {S_WAIT,S_RUN,S_SCAN,S_DONE} st_t;
  st_t st; logic [$clog2(N)-1:0] scan;
  always_ff @(posedge clk) begin
    if (rst) begin st<=S_WAIT; chk<='0; done<=1'b0; scan<='0; end
    else case (st)
      S_WAIT: if (go) begin st<=S_SCAN; chk<='0; scan<='0; done<=1'b0; end
      S_SCAN: begin
        chk <= chk ^ {9'd0, sq[scan*NB +: NB]} ^ 16'(scan);
        if (scan == (N-1)) begin st<=S_DONE; done<=1'b1; end else scan <= scan + 1'b1;
      end
      S_DONE: done<=1'b1;
      default: st<=S_WAIT;
    endcase
  end
  assign tap0 = sq[0*NB +: NB];   // literal tap on carrier loop 0
  assign tap1 = sq[2*NB +: NB];   // literal tap on carrier loop 1
  assign tap2 = sq[4*NB +: NB];   // literal tap on carrier loop 2
  assign tap3 = sq[18*NB +: NB];   // literal tap on carrier loop 3
endmodule
