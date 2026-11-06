`timescale 1ns/1ps
module tb_lane;
  localparam int W=32;
  logic clk=0, rst=1; logic [1:0] op=0, lane=0, rd_lane=0;
  logic signed [W-1:0] seed_a=0, seed_b=0, rd_a, rd_b;
  logic [4:0] rd_cell=0; logic rd_valid; logic [5:0] len0,len1,len2,len3;
  logic [3:0] ovf_lane;
  fib_carrier_lane #(.W(W)) dut(.*);
  always #5 clk=~clk;
  int F[0:40]; int fails=0;
  initial begin F[0]=0; F[1]=1; for(int i=2;i<41;i++) F[i]=F[i-1]+F[i-2]; end
  function automatic int fm1(input int n); fm1 = (n==0)?1:F[n-1]; endfunction

  task automatic o(input int code, input int ln, input int a, input int b); begin
    @(negedge clk); op=code[1:0]; lane=ln[1:0]; seed_a=a; seed_b=b;
    @(posedge clk); @(negedge clk); op=0; end endtask
  task automatic rd(input int ln, input int c); begin
    @(negedge clk); rd_lane=ln[1:0]; rd_cell=c[4:0]; #1; end endtask

  initial begin
    repeat(3) @(posedge clk); @(negedge clk); rst=0; @(posedge clk);

    // 1. seed (0,1) on lane 0, step to the boundary, check every cell vs the oracle
    o(1,0,0,1);
    for(int k=0;k<40;k++) o(2,0,0,0);     // 40 STEPs on a 30-cell lane
    $display("1. LANE 0 seeded (0,1), 40 STEPs on a 30-cell lane");
    $display("   len0=%0d  (expect 30 -- the boundary refused the extra 10)  ovf=%b",len0,ovf_lane[0]);
    if(len0!==30) fails++;
    begin int bad=0;
      for(int n=0;n<30;n++) begin rd(0,n);
        if(rd_a!==(fm1(n)*0+F[n]*1) || rd_b!==(F[n]*0+F[n+1]*1)) bad++; end
      $display("   cells 0..29 vs oracle (F(n-1)a+F(n)b, F(n)a+F(n+1)b): mismatches=%0d  %s",
               bad,bad==0?"PASS":"FAIL");
      if(bad!=0) fails++; end
    rd(0,5); $display("   cell 5 = (%0d,%0d)   expect (5,8)",rd_a,rd_b);
    rd(0,29); $display("   cell 29 = (%0d,%0d)   expect (%0d,%0d)",rd_a,rd_b,F[29],F[30]);

    // 2. validity: cells beyond len must read invalid
    rd(1,0); $display("\n2. lane 1 never seeded: rd_valid=%b  %s",rd_valid,rd_valid==0?"PASS":"FAIL");
    if(rd_valid!==0) fails++;
    rd(0,29); begin logic v29=rd_valid; rd(0,30);
      $display("   lane 0 cell 29 valid=%b   cell 30 valid=%b  %s",v29,rd_valid,
               (v29==1&&rd_valid==0)?"PASS (open string, no wrap)":"FAIL");
      if(!(v29==1&&rd_valid==0)) fails++; end

    // 3. STEP_BACK retracts losslessly: go back 10, forward 10, compare
    begin int a29,b29;
      rd(0,29); a29=rd_a; b29=rd_b;
      for(int k=0;k<10;k++) o(3,0,0,0);
      $display("\n3. 10x STEP_BACK: len0=%0d (expect 20)",len0);
      if(len0!==20) fails++;
      for(int k=0;k<10;k++) o(2,0,0,0);
      rd(0,29);
      $display("   10x STEP forward again: cell 29 = (%0d,%0d)  restored: %s",
               rd_a,rd_b,(rd_a==a29&&rd_b==b29)?"PASS (lossless)":"FAIL");
      if(!(rd_a==a29&&rd_b==b29)) fails++; end

    // 4. four independent lanes
    o(1,1,3,5); o(1,2,2,-1); o(1,3,1,0);
    for(int k=0;k<4;k++) begin o(2,1,0,0); o(2,2,0,0); o(2,3,0,0); end
    $display("\n4. FOUR INDEPENDENT LANES  len=[%0d %0d %0d %0d]",len0,len1,len2,len3);
    rd(1,4); $display("   lane1 seed(3,5) cell4 = (%0d,%0d)  expect (21,34)",rd_a,rd_b);
    if(rd_a!==21||rd_b!==34) fails++;
    rd(2,3); $display("   lane2 seed(2,-1) cell3 = (%0d,%0d)  expect (0,1)",rd_a,rd_b);
    if(rd_a!==0||rd_b!==1) fails++;

    // 5. CONTROL: a wrong oracle must be caught
    rd(0,5); $display("\n5. CONTROL  cell5=(%0d,%0d) vs WRONG expectation (5,9): %s",
             rd_a,rd_b,(rd_b!==9)?"PASS (check can fail)":"FAIL");
    if(rd_b===9) fails++;
    $display("\nfails=%0d",fails);
    $finish;
  end
endmodule
