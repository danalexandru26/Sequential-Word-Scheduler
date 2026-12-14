`timescale 1ns / 1ps

module tb_wordSender;

    // IP Clocking and Control
    logic clk;
    logic rst;
    logic start;

    logic[127:0] key_in;
    logic[127:0] nonce_in;
    logic[127:0] msg_in;
    logic[31:0] bdo;
    logic[127:0] ct_out;
    logic[63:0] tag_out;

    // Ciphertext
    logic bdo_valid;
    logic bdo_ready;

    logic bdi_ready;
    logic[3:0] bdi_valid;

    // Key handshake signals.
    logic key_ready;
    logic key_valid;

    // 32-bit  registers for key and data.
    logic[31:0] bdi;
    logic[31:0] key_out;

    // Flow control signals.
    logic bdi_eot;
    logic bdi_eoi;
    logic[3:0] bdi_type;
    logic[3:0] bdo_type;
    logic busy;
    logic done;
    logic[3:0] mode;
    
    word_sender uut (
        .clk(clk),
        .rst(rst),
        .start(start),

        .key_in(key_in),
        .nonce_in(nonce_in),
        .msg_in(msg_in),
        .bdo(bdo),
        .ct_out(ct_out),
        .tag_out(tag_out),

        .bdo_valid(bdo_valid),
        .bdo_ready(bdo_ready),

        .bdi_ready(bdi_ready),
        .bdi_valid(bdi_valid),

        .key_ready(key_ready),
        .key_valid(key_valid),

        .bdi(bdi),
        .key_out(key_out),

        .bdi_eot(bdi_eot),
        .bdi_eoi(bdi_eoi),
        .bdi_type(bdi_type),
        .bdo_type(bdo_type),
        .busy(busy),
        .done(done),
        .mode(mode)    
    );

        ascon_core core (
        .clk(clk),
        .rst(rst),

        .key(key_out),
        .key_valid(key_valid),
        .key_ready(key_ready),

        .bdi(bdi),
        .bdi_valid(bdi_valid),
        .bdi_ready(bdi_ready),
        .bdi_type(bdi_type),
        .bdi_eot(bdi_eot),
        .bdi_eoi(bdi_eoi),

        .mode(mode),

        .bdo(bdo),
        .bdo_valid(bdo_valid),
        .bdo_ready(bdo_ready),
        .bdo_type(bdo_type),
        .bdo_eot(),
        .bdo_eoo(1'b0),

        .auth(),
        .auth_valid()
    );
    
    always #5 clk = ~clk;
    initial begin
      for (int i=0;i<=12;i++) begin
        $display("t=%0t rst=%b fsm_q=%h msg_pad_q=%b msg_pad_d=%b add_msg_pad=%b idle_done=%b eoi_d=%b ad_pad_d=%b ad_eot_d=%b auth_d=%b dom_sep_done=%b abs_msg=%b",
          $time, rst, core.fsm_q, core.msg_pad_q, core.msg_pad_d, core.add_msg_pad, core.idle_done, core.eoi_d, core.ad_pad_d, core.ad_eot_d, core.auth_d, core.dom_sep_done, core.abs_msg);
        #5;
      end
    end
    
    
    task default_initialize();
        clk = 0;
        key_in = 0;
        nonce_in = 0;
        msg_in = 0;
        #10;
        rst = 1;
        start = 0;
        #10;
        rst = 0;
        #10;
    endtask
    
    task key_stimulus();
        key_in   = 128'h0f0e0d0c_0b0a0908_07060504_03020100;
        nonce_in = 128'h1f1e1d1c_1b1a1918_17161514_13121110;
        msg_in   = 128'h2f2e2d2c_2b2a2928_27262524_23222120;
        #10; start = 1;
        #10; start = 0;
        #10;
    endtask 
    
    initial begin
        default_initialize();
        key_stimulus();
        fork
          begin wait(done); $display("DONE at %t ct=%h tag=%h", $time, ct_out, tag_out); end
          #3000 $display("TIMEOUT fsm_q=%0d", core.fsm_q);
        join_any
        $display("END t=%t fsm_q=%h msg_pad_q=%b msg_pad_d=%b add_msg_pad=%b eoi_q=%b", $time, core.fsm_q, core.msg_pad_q, core.msg_pad_d, core.add_msg_pad, core.eoi_q);
        $finish;
    end
    
endmodule
