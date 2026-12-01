module word_sender(
    input wire clk,
    input wire rst,
    input wire start,
    input wire[127:0] data_in,
    
    input wire out_ready,
    output reg out_valid,

    output reg[31:0] data_out,

    output reg out_last,
    output reg busy,
    output reg done
);

    localparam IDLE = 2'd0;
    localparam SEND = 2'd1;
    localparam DONE = 2'd2;
    
    reg[1:0] state;
    reg[1:0] index;
    
    always_ff @(posedge clk or negedge rst) begin
        if(!rst) begin
            state <= IDLE;
            
            index <=  2'd0;
            out_valid <=  2'd0;
            out_last <=  2'd0;
            
            busy <=  2'd0;
            done <=  2'd0;
            data_out <= 2'd0;
        end else begin
            done <= 0;
            case(state)
                    IDLE: begin
                        if(start == 1'b1) begin
                            state <= SEND;
                           
                            index <= 0;
                            data_out <= data_in[31:0];
                            out_valid <= 1;
                        end
                    end
                    
                    SEND: begin
                        if(out_valid && out_ready) begin
                            if(index == 3) begin
                                state <= DONE;
                                out_valid <= 0;
                            end else begin
                                index <= index + 1;
                                data_out <= data_in[32*(index+1) +:32];
                            end
                        end
                    end
                    
                    DONE: begin
                        done <= 1;
                        busy <= 0;
                        state <= IDLE;
                    end
                default: ; 
            endcase
        end
    end
endmodule