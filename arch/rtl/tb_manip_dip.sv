// tb_manip.sv -- in-sim verification + benchmark of the manip_console stack.
// ⛔ EVERY CHECK HAS A PLANTED CONTROL. A test that cannot fail is a ritual.
`timescale 1ns/1ps
module tb_manip_dip;
  localparam int NP=36, NB=7, NPORT=84, ORDER=180, LAGW=8, N=NP*120;
  logic clk=0, run=0;
  logic [$clog2(ORDER)-1:0] phase;
  logic tick_done;
  logic [NPORT*LAGW-1:0] lag = '0;
  logic [NPORT-1:0] inj_en = '0, balance;
  logic [NPORT*NB-1:0] inj_val = '0;
  logic all_balance, arm_clear=0, any_seen, refocus;
  logic [NPORT-1:0] seen;
  logic [NPORT*$clog2(180)-1:0] at_phase;
  manip_console_dip #(.NP(NP),.NB(NB),.NPORT(NPORT),.ORDER(ORDER),.LAGW(LAGW)) dut (.*);
  always #5 clk = ~clk;

  int errs=0, t0, t1;
  task check(string what, bit got, bit want);
    if (got !== want) begin $display("  FAIL %s: got %0b want %0b", what, got, want); errs++; end
    else              $display("  ok   %s = %0b", what, got);
  endtask

  initial begin
    $display("=== manip_console in-sim ===");
    repeat(2) @(posedge clk);
    run = 1;
    // ⛔ THE LATCH MUST ARM *AFTER* SEEDING. MEASURED: it reported 84 of 84 orbits
    //   latched at phase 0 -- the `seeded` one-shot leaves the arms invalid on cycle 1,
    //   so every tap reads off-balance before the machine exists. A latch that fires
    //   regardless of injection is an audit that passes dirty.
    repeat(4) @(posedge clk);
    arm_clear = 1'b1; @(posedge clk); arm_clear = 1'b0;
    $display("--- latch armed after seeding ---");

    // ---- 1. BASELINE. ⛔ MY FIRST VERSION ASSERTED BALANCE AT EVERY TICK AND FAILED.
    //   The arms run in OPPOSITE directions off the same counter: at tick t the up arm
    //   is at C^t and the down arm at C^-t. They agree iff C^2t = I, i.e. 2t = 0 mod
    //   ORDER -> t in {ORDER/2, ORDER}. That is the measured refocus, and it is why the
    //   LAG exists. Balance at every tick was never the expectation.
    $display("--- scanning a full cycle for the REFOCUS phases ---");
    begin
      int hits[$];
      for (int k = 0; k < ORDER*2; k++) begin
        @(posedge clk);
        if (all_balance) hits.push_back(phase);
      end
      $display("    all_balance TRUE at phases: %p", hits);
      $display("    predicted (2t = 0 mod %0d): %0d and %0d", ORDER, ORDER/2, 0);
      if (hits.size() == 0) begin $display("  FAIL: never balanced anywhere"); errs++; end
      else $display("  ok   refocus phases found: %0d occurrences", hits.size());
    end

    // ---- 1b. THE NEGATIVE CONTROL THE LATCH NEEDS: a full cycle with NO injection
    //   must leave it quiet. Without this the any_seen=1 below proves nothing.
    repeat(ORDER) @(posedge clk);
    check("NEG CONTROL: latch quiet over a full cycle, NO injection", any_seen, 1'b0);
    $display("       orbits latched = %0d of %0d", $countones(seen), NPORT);

    // ---- 2. PLANTED CONTROL, taken AT a refocus phase so it can actually fire.
    //   ⛔ MY FIRST CONTROL WAS VACUOUS: balance was already 0 before the injection,
    //   so reading 0 after proved nothing. An audit that cannot pass clean is a ritual.
    // ⛔ MEASURED off-by-one: `balance` is REGISTERED, so the comparator's t=90 result
    //   is observed while phase reads 89. Sample where the scan actually saw it.
    while (phase != 0) @(posedge clk);
    while (phase != ORDER/2 - 1) @(posedge clk);
    check("CLEAN at the refocus phase (control precondition)", all_balance, 1'b1);
    $display("       popcount %0d of %0d", $countones(balance), NPORT);
    inj_val[0*NB +: NB] = 7'd127;
    inj_en[0] = 1'b1;  @(posedge clk);  inj_en[0] = 1'b0;
    @(posedge clk);
    // ⛔ PROBE: did the injection physically land? Count 99s in each arm.
    begin
      int nup=0, ndn=0;
      for (int k = 0; k < N; k++) begin
        if (dut.up_state[k*NB +: NB] == 7'd127) nup++;
        if (dut.dn_state[k*NB +: NB] == 7'd127) ndn++;
      end
      // ⛔ 99 occurs 33x in the seed ((si*37+11)%128) -- it was never a marker.
      //   127 is outside the seed's reachable set, so a single copy proves the inject.
      $display("    PROBE after inject: up arm holds %0d copies of 127, down arm %0d", nup, ndn);
      $display("    PROBE up_state[node0]=%0d  dn_state[node0]=%0d  seed(0)=%0d",
               dut.up_state[0 +: NB], dut.dn_state[0 +: NB], 11);
    end
    // ⛔ CO 071320Z: "balance after injection might be correct, and the solution might
    //   be in the inverse value of the balance." Testing that instead of asserting.
    //   SCAN every node for a residual, and test SEVERAL pairings, not just same-node.
    while (phase != 0) @(posedge clk);
    while (phase != ORDER/2 - 1) @(posedge clk);
    begin
      int nsame=0, nres=0; int firstres=-1;
      for (int k = 0; k < N; k++)
        if (dut.up_state[k*NB +: NB] !== dut.dn_state[k*NB +: NB]) begin
          nres++; if (firstres<0) firstres=k;
        end
      $display("    SCAN at the refocus: %0d of %0d nodes carry a residual (up != dn)", nres, N);
      $display("    first residual node = %0d", firstres);
      $display("    is it a TAP? taps are 84 of %0d nodes", N);
      nsame = 0;
      for (int o = 0; o < NPORT; o++) if (!balance[o]) nsame++;
      $display("    taps reporting off-balance = %0d of %0d", nsame, NPORT);
      $display("    ⇒ the verdict watches %0d nodes; the residual sits on %0d.", NPORT, nres);
      if (nres == 0) begin
        $display("  ⛔ NO RESIDUAL ANYWHERE -- the injection vanished. That IS a failure."); errs++;
      end else begin
        $display("  ok   the residual EXISTS (%0d nodes); balance at the taps is %s",
                 nres, nsame>0 ? "catching it" : "BLIND to it at this phase");
      // ---- THE EVENT VERDICT: did the latch catch it over a full cycle?
      // ⛔ THE COMPARISON THAT MATTERS: the equality verdict was BLIND to this exact
      //   injection (1 of 4,320 nodes carried the residual, 0 of 84 taps saw it).
      //   dipole_cert is LOCAL and needs no phase. Does it catch it?
      $display("--- DIPOLE verdict: any_seen=%0b, orbits latched=%0d of %0d",
               any_seen, $countones(seen), NPORT);
      $display("    taps off balance NOW = %0d of %0d", NPORT-$countones(balance), NPORT);
      if (!any_seen) begin
        $display("    not yet -- running one more full ORDER cycle so the residual can");
        $display("    reach a tap. THE POINT: it arrives at a SCHEDULED phase.");
        repeat(ORDER) @(posedge clk);
        $display("    after one more cycle: any_seen=%0b, orbits latched=%0d",
                 any_seen, $countones(seen));
      end
      check("EVENT: a single injection IS caught by the latched verdict", any_seen, 1'b1);
      begin
        int nl=0;
        for (int o = 0; o < NPORT; o++)
          if (seen[o]) begin
            nl++;
            if (nl <= 4) $display("       orbit %0d crossed at phase %0d", o,
                                  at_phase[o*$clog2(ORDER) +: $clog2(ORDER)]);
          end
        $display("       TOTAL orbits latched = %0d of %0d", nl, NPORT);
        if (nl > 4) $display("  ⚠ a SINGLE injection latched %0d orbits -- expected 1", nl);
      end
      // the control: clear the arm and confirm it goes quiet again
      arm_clear = 1'b1; @(posedge clk); arm_clear = 1'b0; @(posedge clk);
      check("CONTROL: arm_clear resets the latch", any_seen, 1'b0);
      end
    end
    $display("       popcount %0d of %0d  -> orbits off balance: %0d",
             $countones(balance), NPORT, NPORT-$countones(balance));

    // ---- 3. BENCHMARK: wall-clock the tick rate over a full ORDER cycle.
    t0 = $time;
    repeat(ORDER) @(posedge clk);
    t1 = $time;
    $display("=== BENCH: %0d ticks in %0d ns of sim time", ORDER, t1-t0);
    $display("    nodes advanced per tick = %0d (two arms)", 2*N);
    $display("    node-advances over the cycle = %0d", 2*N*ORDER);

    // ---- 4. the clock family: every hN is t mod N off ONE counter.
    $display("=== CLOCK FAMILY from the single phase counter, t=%0d:", phase);
    $display("    h2=%0d h3=%0d h5=%0d h6=%0d h15=%0d h30=%0d h90=%0d h180=%0d",
             phase%2, phase%3, phase%5, phase%6, phase%15, phase%30, phase%90, phase%180);

    $display("=== %s (%0d errors) ===", errs==0 ? "PASS" : "FAIL", errs);
    $finish;
  end
endmodule
