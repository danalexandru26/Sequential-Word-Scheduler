module Sync_FIFO #(parameter WIDTH = 37, parameter DEPTH = 16)(
    input logic clk,
    input logic rst,  
    
    input logic wr_en,
    input logic[WIDTH-1:0] din,
    output logic full,

    input logic rd_en,
    output logic[WIDTH-1:0] dout,
    output logic empty
);
    timeunit 1ns;
    timeprecision 1ps;

    logic[WIDTH-1:0] memory[DEPTH-1:0];
    logic[4:0] rd_ptr = 'd0;
    logic[4:0] wr_ptr = 'd0;

    assign full = (wr_ptr[4] != rd_ptr[4]) && (wr_ptr[3:0] == rd_ptr[3:0]);
    assign empty = (wr_ptr == rd_ptr);
    assign dout = empty ? 'd0 : memory[rd_ptr[3:0]];

    always_ff @(posedge clk) begin
        if(wr_en && !full) begin
            memory[wr_ptr[3:0]] <= din;
        end
    end

    always_ff @(posedge clk or posedge rst) begin
        if(rst) begin
            rd_ptr <= 'd0;
            wr_ptr <= 'd0;
        end else begin
            if(wr_en && !full) begin
                wr_ptr <= wr_ptr+1;
            end 
            
            if(rd_en && !empty) begin
                rd_ptr <= rd_ptr + 1;
            end
        end
    end
endmodule
