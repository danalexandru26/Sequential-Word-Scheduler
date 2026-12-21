        module sec #(parameter WIDTH = 37, parameter DEPTH = 16)(
            input logic clk,
            input logic rst,
            input logic start,
            output logic busy,
            output logic done,
            input logic[127:0] key_in,
            input logic[127:0] nonce_in,
            input logic in_wr,
            input logic[WIDTH-1:0]  in_din,
            output logic in_full,
            input logic out_rd,
            output logic[WIDTH-1:0]  out_dout,
            output logic out_empty,
            output logic[63:0] tag_out
        );
            timeunit 1ns;
            timeprecision 1ps;
        
            // Input FIFO internal wires.
            logic[WIDTH-1:0] fifo_dout;
            logic fifo_empty;
            logic fifo_rd;
        
            // Output FIFO internal wires.
            logic[WIDTH-1:0] ofifo_din;
            logic ofifo_full;
            logic ofifo_wr;
        
            // Scheduler <-> Ascon core
            logic[3:0] mode;
            logic[31:0] key_out;
            logic key_valid;
            logic key_ready;
            logic[31:0] bdi;
            logic[3:0] bdi_valid;
            logic bdi_ready;
            logic[3:0] bdi_type;
            logic bdi_eot;
            logic bdi_eoi;
            logic[31:0] bdo;
            logic bdo_valid;
            logic bdo_ready;
            logic[3:0] bdo_type;
        
            Sync_FIFO #(
                .WIDTH(WIDTH),
                .DEPTH(DEPTH)
            ) input_FIFO (
                .clk(clk),
                .rst(rst),
                .wr_en(in_wr),
                .din(in_din),
                .full(in_full),
                .rd_en(fifo_rd),
                .dout(fifo_dout),
                .empty(fifo_empty)
            );
        
            Sync_FIFO #(
                .WIDTH(WIDTH),
                .DEPTH(DEPTH)
            ) output_FIFO (
                .clk(clk),
                .rst(rst),
                .wr_en(ofifo_wr),
                .din(ofifo_din),
                .full(ofifo_full),
                .rd_en(out_rd),
                .dout(out_dout),
                .empty(out_empty)
            );
        
            wordSender scheduler (
                .clk(clk),
                .rst(rst),
                .start(start),
                .busy(busy),
                .done(done),
                .key_in(key_in),
                .nonce_in(nonce_in),
                .fifo_dout(fifo_dout),
                .fifo_empty(fifo_empty),
                .fifo_rd(fifo_rd),
                .ofifo_full(ofifo_full),
                .ofifo_wr(ofifo_wr),
                .ofifo_din(ofifo_din),
                .mode(mode),
                .key_out(key_out),
                .key_valid(key_valid),
                .key_ready(key_ready),
                .bdi(bdi),
                .bdi_valid(bdi_valid),
                .bdi_ready(bdi_ready),
                .bdi_type(bdi_type),
                .bdi_eot(bdi_eot),
                .bdi_eoi(bdi_eoi),
                .bdo(bdo),
                .bdo_valid(bdo_valid),
                .bdo_ready(bdo_ready),
                .bdo_type(bdo_type),
                .tag_out(tag_out)
            );
        
            ascon_core ascon_core_flat (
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
        endmodule
