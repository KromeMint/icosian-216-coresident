`timescale 1ns/1ps
module tb_native;
  localparam int W=16, NB=7;
  logic clk=0, enable=0, inj_en=0;
  logic signed [W-1:0] inj_a=0, inj_b=0, tap_a, tap_b;
  logic [NB-1:0] tap_label; logic ovf;
  cell6_native #(.W(W)) dut(.*);
  always #5 clk=~clk;
  initial begin
    @(negedge clk); enable=1;
    // does the label return at 30 ticks? (period check on the welded 6-cell)
    begin logic [NB-1:0] l0; int ret=-1;
      #1; l0=tap_label;
      for(int t=1;t<=90;t++) begin @(posedge clk); #1;
        if(tap_label===l0 && ret<0) ret=t; end
      $display("label at the fixed tap: first return to t=0 value at tick %0d", ret);
    end
    // inject ONE value at the single port and watch it reach the tap
    begin int arrive=-1;
      @(negedge clk); inj_en=1; inj_a=16'sd1234; inj_b=16'sd0;
      @(posedge clk); @(negedge clk); inj_en=0;
      for(int t=1;t<=120;t++) begin @(posedge clk); #1;
        if((tap_a===16'sd1234 || tap_b===16'sd1234) && arrive<0) arrive=t; end
      $display("injected 1234 at the single port -> seen at the fixed tap after %0d ticks", arrive);
    end
    // is the payload actually varying (not a 2-state constant)?
    begin int distinct=0; logic signed [W-1:0] seen[0:63]; int ns=0;
      for(int t=0;t<64;t++) begin @(posedge clk); #1;
        begin int f=0;
          for(int i=0;i<ns;i++) if(seen[i]===tap_a) f=1;
          if(!f) begin seen[ns]=tap_a; ns++; end end
      end
      $display("distinct tap_a values over 64 ticks: %0d   (2 would mean involution-in-place)", ns);
    end
    $display("ovf=%b", ovf);
    $finish;
  end
endmodule
