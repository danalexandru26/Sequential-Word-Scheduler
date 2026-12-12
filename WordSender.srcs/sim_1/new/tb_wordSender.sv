`timescale 1ns / 1ps

module tb_wordSender;
    
    reg clk = 0;
    reg rst = 0;
    reg start = 0;
    reg[127:0] data_in = 0;
    reg out_ready = 0;
    
    wire out_valid;
    wire out_last;
    wire busy;
    wire done;
    wire[31:0] out_data;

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
        .out_data(out_data)
    );
    
    always #5 clk = ~clk;
    
    initial begin
        data_in = 128'hDDDD_DDDD_CCCC_CCCC_BBBB_BBBB_AAAA_AAAA;
        #20;
        $finish;
    end
endmodule