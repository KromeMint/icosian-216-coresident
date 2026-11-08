// tb_twobody.sv -- the native two-body potential, with the invariant that catches a sign slip.
//
// ⚑⚑⚑ THE TEST THAT MATTERS MOST IS THE GAUGE: sum_i size_i * num_i == 0 EXACTLY.
//   That is the mean-zero condition the resolvent was solved under, and it survives into the
//   emitted integers (+53500 / -53500). It is a property of THE WHOLE TABLE, so a single wrong
//   sign, a swapped pair, or a truncated numerator breaks it. A per-entry check cannot do that.
//
// ⛔ EXPECTED NUMERATORS ARE HARDCODED FROM arch/twobody.py, not read from the table the DUT
//   also reads. Reading the same .vh the DUT reads would be checking the table against itself.
`timescale 1ns/1ps
`default_nettype none
module tb_twobody;
  localparam int W=8, PW=18;
  logic signed [W-1:0] re_a, re_b;
  logic signed [PW-1:0] pot_num;
  logic [3:0] shell; logic legal;
  int fails=0, checks=0;
  twobody_pair #(.W(W), .PW(PW)) u (.re_a(re_a), .re_b(re_b),
                                    .pot_num(pot_num), .shell(shell), .legal(legal));
  task automatic ck(string lbl, logic cond);
    checks++;
    if (!cond) begin $display("  FAIL %s", lbl); fails++; end
    else            $display("  ok   %s", lbl);
  endtask
  task automatic probe(int a, int b); re_a=W'(a); re_b=W'(b); #1; endtask

  // hardcoded from the generator: shell keys, sizes, exact numerators over DEN=12600
  localparam int EA [0:8] = '{ 2, 0, 1,-1, 0, 1,-1, 0,-2};
  localparam int EB [0:8] = '{ 0, 1, 0, 1, 0,-1, 0,-1, 0};
  localparam int ESZ[0:8] = '{ 1,12,20,12,30,12,20,12, 1};
  localparam int EN [0:8] = '{14804,2309,511,64,-420,-736,-889,-1091,-1196};

  initial begin
    $display("====== 1. ALL NINE SHELLS DECODE TO THE EXACT NUMERATOR ======");
    for (int i=0; i<9; i++) begin
      probe(EA[i], EB[i]);
      ck($sformatf("shell %0d: Re=(%0d,%0d) -> num %0d, legal", i, EA[i], EB[i], EN[i]),
         legal && (pot_num == PW'(EN[i])) && (shell == 4'(i)));
    end

    $display("====== 2. THE GAUGE: sum_i size_i * num_i == 0 EXACTLY ======");
    begin
      int unsigned acc_pos; int unsigned acc_neg; int signed tot;
      tot = 0; acc_pos = 0; acc_neg = 0;
      for (int i=0; i<9; i++) begin
        probe(EA[i], EB[i]);
        tot = tot + ESZ[i] * int'(pot_num);
        if (int'(pot_num) > 0) acc_pos = acc_pos + ESZ[i]*int'(pot_num);
        else                   acc_neg = acc_neg - ESZ[i]*int'(pot_num);
      end
      $display("       positive mass %0d   negative mass %0d   sum %0d", acc_pos, acc_neg, tot);
      ck("the mean-zero gauge holds in the DUT's own outputs", tot == 0);
      ck("and it is non-trivial -- both sides carry real mass, it is not 0 == 0",
         acc_pos > 50000 && acc_neg > 50000);
    end

    $display("====== 3. THE SIGN CHANGE AT THE BELT -- what 1/r^2 cannot do ======");
    probe(0, 0);
    ck("the BELT (Re=(0,0), 30 nodes) is NEGATIVE", legal && (pot_num < 0));
    ck("   and it is exactly -420 = -1/30 * 12600", pot_num == PW'(-420));
    probe(2, 0);
    ck("the SELF shell is positive and largest", legal && (pot_num == PW'(14804)));
    probe(-2, 0);
    ck("the ANTIPODE is the most negative", legal && (pot_num == PW'(-1196)));

    $display("====== 4. MONOTONE DECREASING ACROSS THE NINE SHELLS ======");
    begin
      logic mono; int prev;
      mono = 1'b1;
      probe(EA[0], EB[0]); prev = int'(pot_num);
      for (int i=1; i<9; i++) begin
        probe(EA[i], EB[i]);
        if (!(int'(pot_num) < prev)) mono = 1'b0;
        prev = int'(pot_num);
      end
      ck("the potential is STRICTLY decreasing with separation", mono);
    end

    $display("====== 5. AN ILLEGAL PAIR MUST NOT LOOK LIKE ZERO FORCE ======");
    // ⛔ THE FAULT THIS CATCHES: pot_num = 0 on an illegal input is indistinguishable from
    //   "no interaction" unless `legal` says otherwise. A silent zero force is the worst
    //   failure mode here -- it looks like physics.
    probe(3, 0);
    ck("Re=(3,0) is not a carrier shell -> legal == 0", legal == 1'b0);
    ck("   and pot_num is 0, so the ONLY thing distinguishing it is `legal`", pot_num == '0);
    probe(0, 2);  ck("Re=(0,2) illegal -> legal == 0", legal == 1'b0);
    probe(-1,-1); ck("Re=(-1,-1) illegal -> legal == 0", legal == 1'b0);
    probe(1, 1);  ck("Re=(1,1) illegal -> legal == 0", legal == 1'b0);

    $display("");
    if (fails != 0) $display("=== FAIL tb_twobody: %0d checks, %0d FAILED", checks, fails);
    else            $display("=== PASS tb_twobody: %0d checks, 0 errors", checks);
    $finish;
  end
endmodule
`default_nettype wire
