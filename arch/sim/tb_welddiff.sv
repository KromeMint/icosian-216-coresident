// tb_welddiff.sv -- the difference-form weld certificate, and THE ALIAS CONTROL.
//
// ⛔ THE CONTROL THAT MATTERS: weld_cert.sv (inner-product form) ACCEPTS a wrong up-arm
//    value. MEASURED in arch/weld.py's companion check: at node 0, substituting codebook
//    value 60 for 108 gives the IDENTICAL meeting (2,0), so the inner product cannot tell
//    them apart. weld_diff MUST reject it, because the DIFFERENCE is non-zero.
//    If both forms accept it, this rewrite bought nothing.
`default_nettype none
module tb_welddiff;
  localparam int LW = 12, LANES = 4, TW = 4;
  logic signed [LW-1:0] ua [0:LANES-1], ub [0:LANES-1], da [0:LANES-1], db [0:LANES-1];
  logic [1:0] lid;
  logic cert, orth;
  logic [2*LANES-1:0] bu, bd;
  logic signed [TW-1:0] la, lb;
  weld_diff #(.LW(LW), .LANES(LANES), .TW(TW)) dut
    (.dup_a(ua), .dup_b(ub), .ddn_a(da), .ddn_b(db), .loop_id(lid),
     .cert(cert), .orth(orth), .broke_up(bu), .broke_dn(bd), .lit_a(la), .lit_b(lb));

  int errs = 0;
  task automatic chk(input string nm, input logic [63:0] got, input logic [63:0] want);
    begin
      if ($isunknown(got))   begin $display("  FAIL %s: X/Z", nm); errs++; end
      else if (got !== want) begin $display("  FAIL %s: got %0d want %0d", nm, got, want); errs++; end
      else                   $display("  ok   %s = %0d", nm, got);
    end
  endtask
  task automatic zero_all;
    begin for (int k=0;k<LANES;k++) begin ua[k]=0; ub[k]=0; da[k]=0; db[k]=0; end #1; end
  endtask

  initial begin
    // ---- A: zero difference closes on every loop
    zero_all;
    for (int L=0; L<4; L++) begin
      lid = L[1:0]; #1;
      chk($sformatf("A: loop %0d closes at zero difference", L), cert, 1);
    end

    // ---- B: the literals are REPORTED, not recomputed -- check all four against weld.py
    lid=2'd0; #1; chk("B: loop 0 literal a == +2", la,  2); chk("B: loop 0 literal b ==  0", lb, 0);
    lid=2'd1; #1; chk("B: loop 1 literal a ==  0", la,  0); chk("B: loop 1 literal b ==  0", lb, 0);
    lid=2'd2; #1; chk("B: loop 2 literal a == +2", la,  2); chk("B: loop 2 literal b == -2", $signed(lb), -2);
    lid=2'd3; #1; chk("B: loop 3 literal a ==  0", la,  0); chk("B: loop 3 literal b == -2", $signed(lb), -2);

    // ---- C: the orthogonal flag, and ONLY loop 1
    lid=2'd0; #1; chk("C: loop 0 not orthogonal", orth, 0);
    lid=2'd1; #1; chk("C: loop 1 IS orthogonal",  orth, 1);
    lid=2'd2; #1; chk("C: loop 2 not orthogonal", orth, 0);
    lid=2'd3; #1; chk("C: loop 3 not orthogonal", orth, 0);

    // ---- D: ⛔ THE ALIAS CONTROL. The inner-product form accepts up-arm 60 for 108 at
    //         node 0 -- identical meeting (2,0). In difference form that is a NON-ZERO
    //         difference of 60-108 = -48 on some lane, and it MUST be rejected.
    zero_all; lid=2'd0;
    ua[0] = -12'sd48;   // the aliasing substitution, as a difference
    #1;
    $display("--- D: the value the INNER-PRODUCT form accepted (alias 60 for 108)");
    chk("D: weld_diff REJECTS the alias",            cert, 0);
    chk("D: and it names the lane (up, a-limb 0)",   bu, 8'b0000_0001);
    chk("D: the down arm is reported clean",         bd, 0);

    // ---- E: every lane and limb is covered, both arms -- no blind spot
    begin
      int miss = 0;
      for (int k=0;k<LANES;k++) begin
        zero_all; lid=2'd0; ua[k]=12'sd1; #1; if (cert!==0) miss++;
        zero_all; lid=2'd0; ub[k]=12'sd1; #1; if (cert!==0) miss++;
        zero_all; lid=2'd0; da[k]=12'sd1; #1; if (cert!==0) miss++;
        zero_all; lid=2'd0; db[k]=12'sd1; #1; if (cert!==0) miss++;
      end
      $display("--- E: perturbed all %0d lane/limb/arm positions one at a time", 4*LANES);
      chk("E: EVERY position is caught -- no blind lane", miss, 0);
    end

    // ---- F: CONTROL -- a negative difference is caught too (not just positive)
    zero_all; lid=2'd3; db[2] = -12'sd1; #1;
    chk("F: a NEGATIVE difference on the down arm is caught", cert, 0);
    chk("F: and named on the down arm, b-limb 2", bd, 8'b0100_0000);

    if (errs == 0) $display("=== PASS (0 errors) ===");
    else           $display("=== FAIL (%0d errors) ===", errs);
    $finish;
  end
endmodule
`default_nettype wire
