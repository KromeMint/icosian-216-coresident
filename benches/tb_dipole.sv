`timescale 1ns/1ps
module tb_dipole;
  localparam int W=32, N=32;
  // model the residual field in the bench, drive the cert chain across it
  logic signed [W-1:0] ra [0:N-1], rb [0:N-1];
  logic [N-1:0] certv, activev;
  genvar i;
  generate for (i=1;i<N;i++) begin : g
    dipole_cert #(.W(W)) u (.pa(ra[i-1]),.pb(rb[i-1]),.ca(ra[i]),.cb(rb[i]),
                            .pv(1'b1),.cv(1'b1),.cert(certv[i]),.active(activev[i]));
  end endgenerate
  // place a dipole for delta d at term j:  r[j-1] = (d,0),  r[j] = -phi*(d,0) = (0,-d)
  task automatic clearf(); begin for(int k=0;k<N;k++) begin ra[k]='0; rb[k]='0; end end endtask
  task automatic dip(input int j, input int d); begin
    ra[j-1]=ra[j-1]+d; rb[j-1]=rb[j-1]+0;
    ra[j]  =ra[j]  +0; rb[j]  =rb[j]  -d;
  end endtask
  task automatic show(input string nm); begin
    int nc=0; int na=0; string cs="";
    #1;
    $write("    [dbg ra[9..11]=%0d,%0d,%0d rb=%0d,%0d,%0d] ",ra[9],ra[10],ra[11],rb[9],rb[10],rb[11]);
    for(int k=1;k<N;k++) begin
      if(certv[k]) begin nc++; cs={cs,$sformatf(" %0d",k)}; end
      if(activev[k]) na++;
    end
    $display("  %-26s cert_slots:%-12s count=%0d   active_slots=%0d", nm, cs, nc, na);
  end endtask
  initial begin
    clearf(); show("clean field");
    clearf(); dip(10,1);              show("single d=1 @10");
    clearf(); dip(10,7);              show("single d=7 @10");
    clearf(); dip(10,-3);             show("single d=-3 @10");
    clearf(); dip(5,1); dip(20,1);    show("two, far apart");
    clearf(); dip(10,1); dip(12,1);   show("two, gap 2");
    clearf(); dip(10,1); dip(11,1);   show("two, ADJACENT (overlap)");
    clearf(); dip(3,1); dip(10,2); dip(25,5); show("three, separated");
    // negative control: a nonzero field that is NOT a dipole
    clearf(); ra[10]=1; rb[10]=1;     show("CONTROL: non-dipole blob");
    clearf(); ra[9]=1; ra[10]=1;      show("CONTROL: wrong ratio");
    $finish;
  end
endmodule
