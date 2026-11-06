`timescale 1ns/1ps
module tbn;
  localparam int W=32;
  logic signed [W-1:0] a0,b0,a1,b1,a2,b2,a3,b3;
  logic signed [2*W-1:0] na,nb; logic ok;
  norm_cert #(.W(W)) u(.*);
  logic signed [15:0] mem [0:1079];
  initial $readmemh("machine_init.hex", mem);
  task automatic load(input int n); begin
    a0=mem[n*9+0]; b0=mem[n*9+1]; a1=mem[n*9+2]; b1=mem[n*9+3];
    a2=mem[n*9+4]; b2=mem[n*9+5]; a3=mem[n*9+6]; b3=mem[n*9+7]; #1; end endtask
  initial begin
    #1; load(0);
    $display("node0 coords (%0d,%0d)(%0d,%0d)(%0d,%0d)(%0d,%0d) -> norm=(%0d,%0d) ok=%b",
             a0,b0,a1,b1,a2,b2,a3,b3,na,nb,ok);
    begin int bad=0;
      for(int n=0;n<120;n++) begin load(n); if(!ok) bad++; end
      $display("CLEAN   : nodes failing norm==(4,0): %0d of 120", bad);
    end
    begin int caught=0;
      for(int n=0;n<120;n++) begin
        for(int c=0;c<8;c++) begin
          load(n);
          case(c) 0:a0=a0+1; 1:b0=b0+1; 2:a1=a1+1; 3:b1=b1+1;
                  4:a2=a2+1; 5:b2=b2+1; 6:a3=a3+1; 7:b3=b3+1; endcase
          #1; if(!ok) caught++;
        end
      end
      $display("PERTURB : caught %0d of 960", caught);
    end
    load(7); $display("node7   : norm=(%0d,%0d) ok=%b",na,nb,ok);
    $finish;
  end
endmodule
