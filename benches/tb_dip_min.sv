`timescale 1ns/1ps
module tb_dip_min;
  localparam int W=32;
  logic signed [W-1:0] pa=0, pb=0, ca=0, cb=0;
  logic cert, active;
  dipole_cert #(.W(W)) u(.pa(pa),.pb(pb),.ca(ca),.cb(cb),.pv(1'b1),.cv(1'b1),
                         .cert(cert),.active(active));
  task automatic t(input string nm, input int a,b,c,d); begin
    pa=a; pb=b; ca=c; cb=d; #1;
    $display("  %-30s pred=(%0d,%0d) cur=(%0d,%0d)  cert=%b active=%b", nm,pa,pb,ca,cb,cert,active);
  end endtask
  initial begin
    $display("A VALID DIPOLE: child[j-1]=(d,0), child[j]=-phi*(d,0)=(0,-d)");
    t("clean",            0,0,  0,0);
    t("d=1  valid dipole",1,0,  0,-1);
    t("d=7  valid dipole",7,0,  0,-7);
    t("d=-3 valid dipole",-3,0, 0,3);
    t("golden d=phi",     0,1, -1,-1);
    $display("CONTROLS -- must NOT certify:");
    t("wrong ratio",      1,0,  1,0);
    t("blob",             0,0,  1,1);
    t("off by one",       1,0,  0,-2);
    t("pred zero",        0,0,  0,-1);
    t("sign flipped",     1,0,  0,1);
    $finish;
  end
endmodule
