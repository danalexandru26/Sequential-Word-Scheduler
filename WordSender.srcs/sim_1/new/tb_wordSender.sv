`timescale 1ns / 1ps

module tb_wordSender;
<<<<<<< HEAD
    
    reg clk = 0;
    reg rst = 0;
    reg start = 0;
    reg[127:0] data_in = 0;
    reg out_ready = 0;
    
    wire out_valid;
    wire out_last;
    wire busy;
    wire done;
    wire[31:0] data_out;

    word_sender dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .data_in(data_in),
        .out_ready(out_ready),
        .out_valid(out_valid),
        .out_last(out_last),
        .busy(busy),
        .done(done),
        .data_out(data_out)
    );
    
    always #5 clk = ~clk;
    
    initial begin
        data_in <=  128'haaaaaaaa_aaaaaaaa_bbbbbbbb_bbbbbbbb;
        
       #100 $finish;
    end
=======
>>>>>>> 5c62e5014f6ba16a91c1c99ed72a263f82c4778c

endmodule