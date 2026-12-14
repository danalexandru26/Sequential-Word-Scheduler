module word_sender(
<<<<<<< HEAD
    input wire clk,
    input wire rst,
    input wire start,
    input wire[127:0] data_in,
=======
    input logic clk,
    input logic rst,
    input logic start,
    
    input logic[127:0] key_in,
    input logic[127:0] nonce_in,
    input logic[127:0] msg_in,
    input logic[31:0] bdo,
    output logic[127:0] ct_out,
    output logic[63:0] tag_out,
    
    // Ciphertext
    input logic bdo_valid,
    output logic bdo_ready,
>>>>>>> 5c62e5014f6ba16a91c1c99ed72a263f82c4778c
    

<<<<<<< HEAD
    output reg[31:0] data_out,
=======
    input logic bdi_ready,
    output logic[3:0] bdi_valid,
    
    // Key handshake signals.
    input logic key_ready,
    output logic key_valid,
>>>>>>> 5c62e5014f6ba16a91c1c99ed72a263f82c4778c

    // 32-bit Output registers for key and data.
    output logic[31:0] bdi,
    output logic[31:0] key_out,
    
    // Flow control signals.
    output logic bdi_eot,
    output logic bdi_eoi,
    output logic[3:0] bdi_type,
    input logic[3:0] bdo_type,
    output logic busy,
    output logic done,
    output logic[3:0] mode
);

    localparam IDLE = 3'd0;
    localparam KEY = 3'd1;
    localparam NONCE = 3'd2;
    localparam MSG = 3'd3;
    localparam TAG = 3'd4;
    localparam DONE = 3'd5;

    
    logic[3:0] state;
    logic[2:0] index;
    
    always_ff @(posedge clk or negedge rst) begin
        if(!rst) begin
            state <= IDLE;
            
<<<<<<< HEAD
            index <=  2'd0;
            out_valid <=  2'd0;
            out_last <=  2'd0;
            
            busy <=  2'd0;
            done <=  2'd0;
            data_out <= 2'd0;
=======
            index <= 0;
            bdi_valid <= 0;
            key_valid <= 0;
            bdi_eot <= 0;
            bdi_eoi <= 0;
            bdo_ready <= 0;
                        
            mode <= 0;
            busy <= 0;
            done <= 0;

>>>>>>> 5c62e5014f6ba16a91c1c99ed72a263f82c4778c
        end else begin
            done <= 0;
            case(state)
                    IDLE: begin
                        if(start == 1'b1) begin
                            // Begin key transfer.
                            state <= KEY;
                            
                            // Set Mode and Busy status.
                            mode <= 1;
                            busy <= 1;
                            
                            // Key Transfer Preamble. Schedule the first 32-bit word.
                            index <= 0;
<<<<<<< HEAD
                            data_out <= data_in[31:0];
                            out_valid <= 1;
=======
                            key_out <= key_in[31:0];
                            key_valid <= 1;
>>>>>>> 5c62e5014f6ba16a91c1c99ed72a263f82c4778c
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
<<<<<<< HEAD
                                data_out <= data_in[32*(index+1) +:32];
=======
                                key_out <= key_in[(index+1)*32 +: 32];
>>>>>>> 5c62e5014f6ba16a91c1c99ed72a263f82c4778c
                            end
                        end
                    end
                    
                   NONCE: begin
                    if(bdi_valid != 0 && bdi_ready) begin
                        if(index == 3) begin
                            state <= MSG;
                            
                            index <= 0;
                            bdi_valid <= 4'hF;
                            bdi_type <= 3;
                            bdi_eot <= 0;
                            
                            // Ready to receive produced ciphertext word.
                            bdo_ready <= 1;
                            bdi <= msg_in[31:0];  
                          
                        end else begin
                            index <= index + 1;
                            bdi <= nonce_in[(index+1)*32 +:32];
                            
                            // Next 32-bit nonce word is the last. Schedule bdi_eot.
                            if(index == 2) begin
                                bdi_eot <= 1;
                            end
                        end
                    end
                   end
                   
                   MSG: begin
                        if(bdi_valid != 0 && bdi_ready) begin
                            // Store incoming ciphertext
                            ct_out[index*32 +:32] <= bdo;
                            
                            if(index == 3) begin
                                state <= TAG;
                                
                                index <= 0;
                                bdi_valid <= 0;
                                bdi_eot <= 0;
                                bdi_eoi <= 0;
                                
                            end else begin
                                index <= index + 1;
                                bdi <= msg_in[(index+1)*32 +:32];
                                
                                if(index == 2) begin
                                    bdi_eot <= 1;
                                    bdi_eoi <= 1;
                                end
                            end
                        end
                   end
                   
                   TAG: begin
                      if(bdo_valid && bdo_ready && bdo_type == 4) begin
                        index <= index + 1;
                        
                        if(index < 2) begin
                            tag_out[32*index +: 32] <= bdo;
                        end
                        
                        if(index == 3) begin
                            state <= DONE;
                            
                            index <= 0;
                            bdo_ready <= 0;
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