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


    task load_crypto(logic[127:0] i_key, logic[127:0] i_nonce);
        /* Load input key and nonce */
        key_in = i_key;
        nonce_in = i_nonce;
        
        @(posedge clk);
        start = 1;
        @(posedge clk);
        start = 0;
    endtask;

    task write_word(logic [31:0] data, logic[3:0] keep, logic last);
        in_din = {last, keep, data};
        in_wr = 1;
        @(posedge clk);

        in_wr = 0;
    endtask;

    task reset;
        rst = 1;
        @(posedge clk);

        rst = 0;
        @(posedge clk);
    endtask;

    initial begin
        $dumpfile("sec.vcd");
        $dumpvars(0, tb_sec);

        reset;
        #10;

        load_crypto(128'h0f0e0d0c0b0a09080706050403020100,
                    128'h1f1e1d1c1b1a19181716151413121110
        );
        @(posedge clk);

        write_word(32'h23222120, 4'b1111, 0);
        write_word(32'h27262524, 4'b1111, 1);

        #1000;
        $finish;
    end
endmodule
