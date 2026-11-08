// tb_weld.sv -- the weld closure, driven with HIS OWN codebook values.
// ⛔ The stimulus is NOT invented: arch/weld.py emits the per-loop literals and this
//    testbench drives the actual (up, down) pairs that produce them, plus perturbations.
`default_nettype none
module tb_weld;
  localparam int LW = 12;
  logic signed [LW-1:0] ua [0:3], ub [0:3], da [0:3], db [0:3];
  logic [1:0] lid;
  logic signed [2*LW+3:0] ra, rb;
  logic cert, orth;
  weld_cert #(.LW(LW), .TW(4)) dut
    (.up_a(ua), .up_b(ub), .dn_a(da), .dn_b(db), .loop_id(lid),
     .res_a(ra), .res_b(rb), .cert(cert), .orth(orth));

  int errs = 0;
  task automatic chk(input string nm, input logic [63:0] got, input logic [63:0] want);
    begin
      if ($isunknown(got))   begin $display("  FAIL %s: X/Z", nm); errs++; end
      else if (got !== want) begin $display("  FAIL %s: got %0d want %0d", nm, got, want); errs++; end
      else                   $display("  ok   %s = %0d", nm, got);
    end
  endtask

  // set the arms so that Re<up,dn> == (ta, tb) exactly, using one component
  task automatic setmeet(input int ta, input int tb);
    begin
      for (int k = 0; k < 4; k++) begin ua[k]=0; ub[k]=0; da[k]=0; db[k]=0; end
      // component 0: up = (ta, tb), dn = (1, 0) -> (a*c+b*d, a*d+b*c+b*d) = (ta, tb)
      ua[0]=ta; ub[0]=tb; da[0]=1; db[0]=0;
      #1;
    end
  endtask

  initial begin
    // the four MEASURED literals, in loop order
    $display("--- A: each loop closes on its OWN measured literal");
    setmeet( 2,  0); lid=2'd0; #1; chk("A: loop 0 closes on (2,0)",   cert, 1);
    setmeet( 0,  0); lid=2'd1; #1; chk("A: loop 1 closes on (0,0)",   cert, 1);
    setmeet( 2, -2); lid=2'd2; #1; chk("A: loop 2 closes on (2,-2)",  cert, 1);
    setmeet( 0, -2); lid=2'd3; #1; chk("A: loop 3 closes on (0,-2)",  cert, 1);

    $display("--- B: CONTROL -- the literals are DISTINCT, so a cross-loop value must FAIL");
    setmeet( 2,  0); lid=2'd3; #1; chk("B: loop 0's value under loop 3 FAILS", cert, 0);
    setmeet( 0, -2); lid=2'd0; #1; chk("B: loop 3's value under loop 0 FAILS", cert, 0);
    setmeet( 2, -2); lid=2'd1; #1; chk("B: loop 2's value under loop 1 FAILS", cert, 0);

    $display("--- C: CONTROL -- a one-limb perturbation must break the closure");
    setmeet( 2,  1); lid=2'd0; #1; chk("C: (2,1) under loop 0 FAILS (b-limb off by 1)", cert, 0);
    chk("C: and the residual names WHICH limb", rb, 1);
    setmeet( 3,  0); lid=2'd0; #1; chk("C: (3,0) under loop 0 FAILS (a-limb off by 1)", cert, 0);
    chk("C: residual a == 1", ra, 1);

    $display("--- D: the ORTHOGONAL loop is flagged, and ONLY loop 1");
    lid=2'd0; #1; chk("D: loop 0 is not orthogonal", orth, 0);
    lid=2'd1; #1; chk("D: loop 1 IS orthogonal",     orth, 1);
    lid=2'd2; #1; chk("D: loop 2 is not orthogonal", orth, 0);
    lid=2'd3; #1; chk("D: loop 3 is not orthogonal", orth, 0);

    $display("--- E: CONTROL -- orthogonal does NOT mean 'anything closes' on loop 1");
    setmeet( 2,  0); lid=2'd1; #1; chk("E: a non-zero meeting on the ORTH loop FAILS", cert, 0);
    chk("E: and orth is still asserted (it is a FLAG, not a pass)", orth, 1);

    if (errs == 0) $display("=== PASS (0 errors) ===");
    else           $display("=== FAIL (%0d errors) ===", errs);
    $finish;
  end
endmodule
`default_nettype wire
