module word_sender(
    input logic clk,
    input logic rst,
    input logic start,
    input logic[127:0] nonce_in,
    input logic[127:0] key_in,
    
    input logic bdi_ready,
    output logic[3:0] bdi_valid,
    
    input logic key_ready,
    output logic key_valid,

    output logic[31:0] bdi,
    output logic[31:0] key_out,
    
    output logic bdi_eot,
    output logic[3:0] bdi_type,
    output logic busy,
    output logic done,
    output logic[3:0] mode
);

    localparam IDLE = 8'd0;
    localparam KEY = 8'd1;
    localparam NONCE = 8'd2;
    localparam SEND = 8'd3;
    localparam DONE = 8'd4;

    
    logic[7:0] state;
    logic[1:0] index;
    
    always_ff @(posedge clk or negedge rst) begin
        if(!rst) begin
            state <= IDLE;
            
            index <= 0;
            bdi_valid <= 0;
            key_valid <= 0;
            bdi_eot <= 0;
            
            mode <= 0;
            busy <= 0;
            done <= 0;
        end else begin
            done <= 0;
            case(state)
                    IDLE: begin
                        if(start == 1'b1) begin
                            //Begin Key Transfer.
                            state <= KEY;
                            
                            // Set Mode and Busy status.
                            mode <= 1;
                            busy <= 1;
                            
                            // Key Transfer Preamble. Schedule the first 32-bit word.
                            index <= 0;
                            key_out <= key_in[31:0];
                            key_valid <= 1;
                        end
                    end
                    
                    KEY: begin
                        // Activates the core's encryption pathway. Reset to 0 to prevent spurious core wake-up.
                        mode <= 0;
                        if(key_valid && key_ready) begin
                            if(index == 3) begin
                                state <= NONCE;
                                
                                // Prepare the word scheduler for nonce transfer.
                                key_valid <= 0;
                                index <= 0;
                                
                                bdi_valid <= 4'hF;
                                bdi_type <= 1;                               
                                
                                bdi <= nonce_in[31:0];
                            end else begin
                                index <= index + 1;
                                key_out <= key_in[(index+1)*32 +: 32];
                            end
                        end
                    end
                    
                   NONCE: begin
                    if(bdi_valid != 0 && bdi_ready) begin
                        if(index == 3) begin
                            state <= DONE;
                            
                            bdi_valid <= 0;
                            bdi_eot <= 0;
                        end else begin
                            index <= index + 1;
                            bdi <= nonce_in[(index+1)*32 +:32];
                            
                            //Next 32-bit nonce word is the last. Schedule bdi_eot.
                            if(index == 2) begin
                                bdi_eot <= 1;
                            end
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