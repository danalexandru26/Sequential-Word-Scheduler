module tb_sec();

    timeunit 1ns;
    timeprecision 1ps;

    localparam int WIDTH = 37;
    localparam int DEPTH = 16;
    
    logic clk;
    logic rst;
    logic start;
    logic busy;
    logic done;
    logic[127:0] key_in;
    logic[127:0] nonce_in;
    logic in_wr;
    logic[WIDTH-1:0]  in_din;
    logic in_full;
    logic out_rd;
    logic[WIDTH-1:0]  out_dout;
    logic out_empty;
    logic[63:0] tag_out;

    sec #(
        .WIDTH(WIDTH),
        .DEPTH(DEPTH)
    ) sec_module (
        .clk(clk),
        .rst(rst),
        .start(start),
        .busy(busy),
        .done(done),
        .key_in(key_in),
        .nonce_in(nonce_in),
        .in_wr(in_wr),
        .in_din(in_din),
        .in_full(in_full),
        .out_rd(out_rd),
        .out_dout(out_dout),
        .out_empty(out_empty),
        .tag_out(tag_out)
    );

    always #5 clk = ~clk;

    task reset;
        rst = 1;
        #10;
        rst = 0;
        #10;
    endtask;

    initial begin
        $dumpfile("sec.vcd");
        $dumpvars(0, tb_sec);

        reset;
        #100;
        $finish;
    end
endmodule
