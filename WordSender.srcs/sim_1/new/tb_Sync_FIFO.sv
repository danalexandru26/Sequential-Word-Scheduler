`timescale 1ns / 1ps

module tb_Sync_FIFO;

     localparam WIDTH = 37;
     localparam DEPTH = 16;
     
     logic clk;
     logic rst;  
    
     logic wr_en;
     logic[WIDTH:0] din;
     logic full;

     logic rd_en;
     logic[WIDTH:0] dout;
     logic empty;
     
     Sync_FIFO dut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .din(din),
        .full(full),
        .rd_en(rd_en),
        .dout(dout),
        .empty(empty)
     );
     
     always #5 clk = ~clk;
     
     task initialize();
        clk = 0;
        rst = 1;
        wr_en = 0;
        rd_en = 0;
        
        din = 'd0;
        dout = 'd0;
        #10;
        
        rst = 0;
        #10;
     endtask

     task stimulus();
         din <= 'd255;
         wr_en <= 1;
         #10;

         wr_en <= 0;
         #10;
     endtask
     
     initial begin
        initialize();
        stimulus();
        
        wait(!rd_en);
        $finish;
     end
endmodule