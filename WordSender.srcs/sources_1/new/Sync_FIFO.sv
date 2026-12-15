module Sync_FIFO #(parameter WIDTH = 37, parameter DEPTH = 16)(
    input logic clk,
    input logic rst,  
    
    input logic wr_en,
    input logic[WIDTH:0] din,
    output logic full,

    input logic rd_en,
    output logic[WIDTH:0] dout,
    output logic empty
);
    logic[WIDTH:0] memory[DEPTH-1:0];
    logic[4:0] count = 'd0;

    assign full = (count == DEPTH);
    assign empty = (count == 0);

    always_ff @(posedge clk or posedge rst) begin
        if(rst) begin
            count <= 0;
        end else begin
            if(wr_en && !full) begin
                memory[count] <= din;
                count <= count + 1;
            end 
        end
    end
endmodule