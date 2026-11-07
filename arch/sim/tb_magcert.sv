// tb_magcert.sv -- THE MAGNITUDE PAIR'S SEMANTICS, exhaustively, with the phi^2 trap named.
//
// Two devices under test:
//   1. mag_norm.sv      -- exponent -> limbs -> verdict -> correction
//   2. manip_stack.sv   -- does the MAGNITUDE pair actually gate the string's verdict?
//
// ⛔ THE TABLE IS CHECKED AGAINST AN INDEPENDENT METHOD. mag_table.vh is emitted by
//    arch/magnitude.py, so comparing the RTL to that same file proves only that the copy
//    happened. Here the limbs are recomputed by REPEATED Z[phi] MULTIPLICATION inside the
//    testbench -- the definition of phi^n, not a second lookup. That catches an emit bug,
//    an index-offset bug and a sign bug, which a copy-compare cannot.
`default_nettype none
module tb_magcert;
  localparam int EXPW = 6, LIMBW = 25, MEXP = 15;

  // ---------------- DUT 1
  logic signed [EXPW-1:0]  m;
  logic signed [LIMBW-1:0] na, nb;
  logic                    ok, in_range;
  logic signed [EXPW-1:0]  m_fix;
  mag_norm #(.EXPW(EXPW), .LIMBW(LIMBW)) u_mag
    (.m(m), .na(na), .nb(nb), .ok(ok), .m_fix(m_fix), .in_range(in_range));

  // ---------------- DUT 2
  localparam int W = 8, NPAIR = 6, NTAP = 84;
  logic clk = 0, go = 0, arm_clear = 0, push = 0;
  logic [2:0] wr_pair = 0; logic [W-1:0] wr_lane = 0;
  logic [10:0] t; logic [7:0] h180, deg; logic [1:0] pt;
  logic gs, fn, any_cert, any_seen;
  logic [NPAIR*W-1:0] rd_head; logic [NTAP-1:0] certw, seenw;
  logic [NPAIR-1:0] pair_ok, pair_used;
  always #5 clk = ~clk;
  manip_stack #(.W(W), .NPAIR(NPAIR), .NTAP(NTAP)) u_st (
    .clk(clk), .go(go), .arm_clear(arm_clear), .t(t), .h180(h180), .deg(deg),
    .phi_trit(pt), .gsign(gs), .focus_now(fn), .wr_shift(push), .wr_pair(wr_pair),
    .wr_lane(wr_lane), .rd_head(rd_head), .cert(certw), .seen(seenw),
    .pair_ok(pair_ok), .pair_used(pair_used), .any_cert(any_cert), .any_seen(any_seen));

  // ⛔⛔ RACE, AND IT COST ME A FALSE "the injection does nothing". Deasserting wr_shift
  //   IMMEDIATELY after @(posedge clk) puts the write in the SAME TIME STEP as the edge, so
  //   two always_ff blocks in the DUT can sample DIFFERENT values of it -- the chain saw 1
  //   and shifted, the commit register saw 0 and never loaded. A standalone probe that held
  //   wr_shift for a whole cycle showed the DUT path was correct all along.
  //   ⇒ HOLD THE STROBE PAST THE EDGE: #1 before deasserting.
  task automatic pushv(input int p, input logic [W-1:0] v);
    begin wr_pair = p[2:0]; wr_lane = v; push = 1; @(posedge clk); #1 push = 0; @(posedge clk); end
  endtask

  int errs = 0;
  task automatic chk(input string nm, input logic [63:0] got, input logic [63:0] want);
    begin
      if ($isunknown(got))   begin $display("  FAIL %s: X/Z", nm); errs++; end
      else if (got !== want) begin $display("  FAIL %s: got %0d want %0d", nm, got, want); errs++; end
      else                   $display("  ok   %s = %0d", nm, got);
    end
  endtask

  // ---- Z[phi] by repeated multiplication: the INDEPENDENT method.
  //      (a+b.phi)(c+d.phi) = (ac+bd) + (ad+bc+bd).phi     [phi^2 = phi+1]
  longint ea, eb;
  task automatic ref_norm(input int mm);
    longint ra, rb, sa, sb, ta, tb;
    begin
      // s = phi^mm by repeated multiply (phi for mm>0, phi^-1 = phi-1 for mm<0)
      sa = 1; sb = 0;
      for (int i = 0; i < (mm >= 0 ? mm : -mm); i++) begin
        if (mm >= 0) begin ta = sa*0 + sb*1;        tb = sa*1 + sb*0 + sb*1;        end
        else         begin ta = sa*(-1) + sb*1;     tb = sa*1 + sb*(-1) + sb*1;     end
        sa = ta; sb = tb;
      end
      // norm = 4 * s^2
      ra = sa*sa + sb*sb;  rb = sa*sb + sb*sa + sb*sb;
      ea = 4*ra; eb = 4*rb;
    end
  endtask

  int nbad_ok, nbad_limb, nalias;
  initial begin
    // ================= A: EXHAUSTIVE over the whole table domain =================
    nbad_ok = 0; nbad_limb = 0;
    for (int mm = -MEXP; mm <= MEXP; mm++) begin
      m = mm[EXPW-1:0]; #1;
      ref_norm(mm);
      if (na !== ea[LIMBW-1:0] || nb !== eb[LIMBW-1:0]) begin
        nbad_limb++;
        if (nbad_limb <= 3)
          $display("    LIMB MISMATCH m=%0d: rtl=(%0d,%0d) ref=(%0d,%0d)", mm, na, nb, ea, eb);
      end
      if (ok !== (mm == 0)) begin
        nbad_ok++;
        if (nbad_ok <= 3) $display("    VERDICT MISMATCH m=%0d: ok=%0b", mm, ok);
      end
      if (m_fix !== (-mm)) begin $display("    m_fix MISMATCH m=%0d: %0d", mm, m_fix); errs++; end
      if (!in_range) begin $display("    in_range dropped inside the domain, m=%0d", mm); errs++; end
    end
    $display("--- A: all %0d exponents in [-%0d,%0d], limbs vs REPEATED Z[phi] MULTIPLY",
             2*MEXP+1, MEXP, MEXP);
    chk("A: limbs match the independent method", nbad_limb, 0);
    chk("A: ok is TRUE at m==0 and FALSE everywhere else", nbad_ok, 0);

    // ================= B: THE phi^2 TRAP, named =================
    m = 6'sd1; #1;
    $display("--- B: m=1 (phi^2). na=%0d nb=%0d ok=%0b   <- the CO's trap", na, nb, ok);
    chk("B: na reads 4 at m=1 -- the a-lane LOOKS normalized", na, 4);
    chk("B: nb is NOT 0 at m=1 -- the phi-lane is the discriminator", nb, 4);
    chk("B: so ok is FALSE", ok, 0);
    m = 6'sd0; #1;
    chk("B CONTROL: at m=0 na==4 AND nb==0, ok TRUE", {na == 4, nb == 0, ok}, 7);

    // ================= C: out of domain is NOT MEASURED, never a false balance =========
    m = -6'sd20; #1;
    $display("--- C: m=-20, outside the +-%0d table", MEXP);
    chk("C: in_range is 0", in_range, 0);
    chk("C: and ok is 0 -- an out-of-domain magnitude NEVER reads balanced", ok, 0);

    // ================= D: the MAGNITUDE GATES THE STRING in manip_stack ==============
    repeat (4) @(posedge clk); go = 1; @(posedge clk);
    // a legitimate dipole into field pairs 0..2; magnitude left BALANCED (all-zero)
    // ⛔ the dipole stimulus is gone: FIELD 1 has zero DOF and a dipole is not a fixed
    //   point of the advance. The static state certifies, so the magnitude is isolated.
    #1;
    $display("--- D: fields written, magnitude BALANCED. pair_used=%b pair_ok=%b certs=%0d",
             pair_used, pair_ok, $countones(certw));
    chk("D: the magnitude pair is LIVE even at balance", pair_used[3], 1);
    chk("D: the magnitude CERTIFIES at balance", pair_ok[3], 1);
    chk("D: and the string certifies", certw[0], 1);

    // ================= E: CONTROL -- inject a magnitude of phi^1 and it must VETO ======
    pushv(3, 8'sd1);   // exponent 1 into the magnitude pair = the phi^2 trap
    #1;
    $display("--- E: magnitude exponent 1 injected. pair_ok=%b certs=%0d",
             pair_ok, $countones(certw));
    chk("E: the magnitude pair now FAILS", pair_ok[3], 0);
    chk("E: and it VETOES the string -- an unnormalized magnitude cannot certify", certw[0], 0);

    // ================= F: CONTROL -- renormalize by m_fix and balance returns =========
    // m_fix for m=1 is -1; shifting a 0 back into the head restores balance at this string.
    pushv(3, 8'sd0);
    #1;
    $display("--- F: renormalized. pair_ok=%b certs=%0d", pair_ok, $countones(certw));
    chk("F: the magnitude certifies again", pair_ok[3], 1);
    chk("F: and the string recovers", certw[0], 1);

    if (errs == 0) $display("=== PASS (0 errors) ===");
    else           $display("=== FAIL (%0d errors) ===", errs);
    $finish;
  end
endmodule
`default_nettype wire
