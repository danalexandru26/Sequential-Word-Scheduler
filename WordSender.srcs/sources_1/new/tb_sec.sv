module tb_sec();

    timeunit 1ns;
    timeprecision 1ps;

    localparam int WIDTH = 37;
    localparam int DEPTH = 16;

    // Testbench statistics tracking.
    int idx = 0;
    int correct_ct = 0;
    int correct_tag = 0;


    int fd;
    int len;
    logic[127:0] key;
    logic[127:0] nonce;
    logic[511:0] msg;
    logic[511:0] ct;
    logic[63:0] tag;
    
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

    task automatic load_message(int len, logic[511:0] msg);
        logic[3:0] keep = 4'hF;
        logic[WIDTH-1:0] word;

        int words = (len + 3)/4;
        for(int i = 0; i < words; ++i) begin
            if(i == words-1) begin
                keep = (len % 4 == 0) ? 4'hF : 4'hF >> (4 - len % 4);
                word = {1'b1, keep, msg[32 * i +:32]};
            end else begin
                keep = 4'hF;
                word = {1'b0, keep, msg[32*i +:32]};
            end

            while(in_full) @(posedge clk);
            in_din = word;
            in_wr = 1; @(posedge clk);
            in_wr = 0;
        end
    endtask;

    task read_ciphertext(int len, logic[511:0] i_ct);

    endtask;

    task write_word(logic [31:0] data, logic[3:0] keep, logic last);
        in_din = {last, keep, data};
        in_wr = 1;
        @(posedge clk);

        in_wr = 0;
    endtask;

    task reset;
        // Initialize wires
        rst = 1;
        clk = 0;
        start = 0;
        in_wr = 0;
        out_rd = 0;
        @(posedge clk);

        rst = 0;
        @(posedge clk);
    endtask;

    initial begin
        $dumpfile("sec.vcd");
        $dumpvars(0, tb_sec);

        fd = $fopen("frames.txt", "r");
        if(fd ==0) begin
            $fatal(1, "KATs cannot be sourced");
        end

        reset;
        while($fscanf(fd, "%d %h %h %h %h %h\n", len, key, nonce, msg, ct, tag) == 6) begin
            idx +=1;

            // Load key and nonce. Wait until the core asserts busy.
            load_crypto(key, nonce);
            load_message(len, msg);
        end
        
        @(posedge clk);

        while(!done) @(posedge clk);

        $finish;
    end
endmodule
