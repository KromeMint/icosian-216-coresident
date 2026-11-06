`timescale 1ns/1ps
module tb_dt2;
  localparam int W=32;
  logic signed [W-1:0] c0a,c0b,c1a,c1b,c2a,c2b,d1a,d1b,resa,resb; logic consistent;
  fib_difftree #(.W(W)) dt(.*);
  int F[0:40];
  initial begin
    F[0]=0; F[1]=1; for(int i=2;i<41;i++) F[i]=F[i-1]+F[i-2];
    // CONSISTENT: a genuine Fibonacci window. cell c = phi^(n-c) of the seed,
    // so with head = (F(n),F(n+1)) we have c1=(F(n-1),F(n)), c2=(F(n-2),F(n-1)).
    $display("CONSISTENT WINDOWS (true Fibonacci triples)");
    for(int n=3;n<16;n++) begin
      c0a=F[n];   c0b=F[n+1];
      c1a=F[n-1]; c1b=F[n];
      c2a=F[n-2]; c2b=F[n-1];
      #1;
      $display("  n=%2d c0=(%0d,%0d) c1=(%0d,%0d) c2=(%0d,%0d) d1=(%0d,%0d) res=(%0d,%0d) cons=%b",
               n,c0a,c0b,c1a,c1b,c2a,c2b,d1a,d1b,resa,resb,consistent);
    end
    // NEGATIVE CONTROL: break each input by +1 and show the residual leaves zero
    $display("\nNEGATIVE CONTROL -- perturb one lane of one cell by +1");
    c0a=F[10]; c0b=F[11]; c1a=F[9]; c1b=F[10]; c2a=F[8]; c2b=F[9]; #1;
    $display("  clean          res=(%0d,%0d) cons=%b",resa,resb,consistent);
    c0a=F[10]+1; #1; $display("  c0a+1          res=(%0d,%0d) cons=%b",resa,resb,consistent);
    c0a=F[10];   c0b=F[11]+1; #1; $display("  c0b+1          res=(%0d,%0d) cons=%b",resa,resb,consistent);
    c0b=F[11];   c1a=F[9]+1;  #1; $display("  c1a+1          res=(%0d,%0d) cons=%b",resa,resb,consistent);
    c1a=F[9];    c1b=F[10]+1; #1; $display("  c1b+1          res=(%0d,%0d) cons=%b",resa,resb,consistent);
    c1b=F[10];   c2a=F[8]+1;  #1; $display("  c2a+1          res=(%0d,%0d) cons=%b",resa,resb,consistent);
    c2a=F[8];    c2b=F[9]+1;  #1; $display("  c2b+1          res=(%0d,%0d) cons=%b",resa,resb,consistent);
    c2b=F[9]; #1; $display("  restored       res=(%0d,%0d) cons=%b",resa,resb,consistent);
    // and a NON-Fibonacci window that happens to have the right magnitudes
    $display("\nNON-FIBONACCI window (3,5),(2,3),(1,1):");
    c0a=3;c0b=5;c1a=2;c1b=3;c2a=1;c2b=1; #1;
    $display("  res=(%0d,%0d) cons=%b  [d1=(%0d,%0d) vs c2=(1,1)]",resa,resb,consistent,d1a,d1b);
    $finish;
  end
endmodule
