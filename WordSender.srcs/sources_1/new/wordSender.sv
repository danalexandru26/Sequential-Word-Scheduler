module wordSender(
    // Clock and reset
    input  logic         clk,
    input  logic         rst,

    // Control and status
    input  logic         start,
    output logic         busy,
    output logic         done,

    // Key and nonce (from registers)
    input  logic [127:0] key_in,
    input  logic [127:0] nonce_in,

    // Input FIFO (message words, FWFT)
    input  logic [36:0]  fifo_dout,     // {last, keep[3:0], data[31:0]}
    input  logic         fifo_empty,
    output logic         fifo_rd,
    
    // Output FIFO (ciphertext)
    input logic ofifo_full,
    output logic ofifo_wr,
    output logic [36:0] ofifo_din,

    // Ascon core: mode
    output logic [3:0]   mode,

    // Ascon core: key bus
    output logic [31:0]  key_out,
    output logic         key_valid,
    input  logic         key_ready,

    // Ascon core: bdi bus (nonce and message in)
    output logic [31:0]  bdi,
    output logic [3:0]   bdi_valid,     // byte valid, bit 0 = bdi[7:0]
    input  logic         bdi_ready,
    output logic [3:0]   bdi_type,
    output logic         bdi_eot,
    output logic         bdi_eoi,

    // Ascon core: bdo bus (ciphertext and tag out)
    input  logic [31:0]  bdo,
    input  logic         bdo_valid,
    output logic         bdo_ready,
    input  logic [3:0]   bdo_type,

    // Result
    output logic [63:0]  tag_out
);
    timeunit 1ns;
    timeprecision 1ps;

    localparam IDLE = 4'd0;
    localparam KEY = 4'd1;
    localparam NONCE = 4'd2;
    localparam MSG = 4'd3;
    localparam TAG = 4'd4;
    localparam DONE = 4'd5;

    
    logic[3:0] state;
    logic[2:0] index;
    
    // FIFO Signals
    logic [31:0] fifo_data;
    logic [3:0] fifo_keep;
    logic fifo_last;
    
    
    // Ready to receive from Ascon flag. bdo_ready stalls bdi_ready on Ascon side
    assign bdo_ready = ((state == MSG) && !ofifo_full) || ((state == TAG));
    
    // Input FIFO
    assign fifo_data = fifo_dout[31:0];
    assign fifo_keep = fifo_dout[35:32];
    assign fifo_last = fifo_dout[36];
    assign fifo_rd = (state == MSG) && (!bdi_eot) && (bdi_valid == 4'd0 || bdi_ready) && !fifo_empty;
    
    // Output FIFO
    assign ofifo_wr = (state == MSG) && (!ofifo_full) && (bdi_valid != 4'd0 && bdi_ready);
    assign ofifo_din = ofifo_wr ? {bdi_eot, bdi_valid, bdo} : 'd0;
   
    always_ff @(posedge clk or posedge rst) begin
        if(rst) begin
            state <= IDLE;

            index <= 0;
            bdi_valid <= 0;
            key_valid <= 0;
            bdi_eot <= 0;
            bdi_eoi <= 0;
            
            bdi_type <= 0;
            bdi      <= 0;
            key_out  <= 0;
           
            tag_out <= 0;
                        
            mode <= 0;
            busy <= 0;
            done <= 0;   
        end else begin
            done <= 0;
            case(state)
                    IDLE: begin
                        if(start == 1'b1) begin
                            // Begin key transfer
                            state <= KEY;
                            
                            // Set Mode and Busy status
                            mode <= 1;
                            busy <= 1;
                            
                            // Key Transfer Preamble. Schedule the first 32-bit word
                            index <= 0;
                            key_out <= key_in[31:0];
                            key_valid <= 1;
                        end
                    end
                    
                    KEY: begin
                        // Activates the core's encryption pathway. Reset to 0 to prevent spurious core wake-up
                        mode <= 0;
                        if(key_valid && key_ready) begin
                            if(index == 3) begin
                                state <= NONCE;
                                
                                // Prepare the word scheduler for nonce transfer
                                key_valid <= 0;
                                index <= 0;
                                
                                bdi_valid <= 4'hF;
                                bdi_type <= 1;                               
                                
                                bdi <= nonce_in[31:0];
                            end else begin
                                index <= index + 1;
                                key_out <= key_in[(32'(index)+1)*32 +: 32];
                            end
                        end
                    end
                    
                   NONCE: begin
                    if(bdi_valid != 0 && bdi_ready) begin
                        if(index == 3) begin
                            state <= MSG;
                            
                            bdi_valid <= 'd0;
                            index <= 0;
                            bdi_type <= 3;
                            bdi_eot <= 0;
                            
                        end else begin
                            index <= index + 1;
                            bdi <= nonce_in[(32'(index)+1)*32 +:32];
                            
                            // Next 32-bit nonce word is the last. Schedule bdi_eot
                            if(index == 2) begin
                                bdi_eot <= 1;
                            end
                        end
                    end
                   end
                   
                   MSG: begin
                        if(bdi_valid != 0 && bdi_ready) begin
                            // Last word
                            if(bdi_eot) begin
                                state <= TAG;
                                
                                bdi_valid <= 'd0;
                                bdi_eot <= 0;
                                bdi_eoi <= 0;
                            end else begin
                                bdi_valid <= 'd0;        
                            end
                        end
                        
                        if(fifo_rd) begin
                                // FIFO is first word fall-through. Data can be directly extracted
                                bdi <= fifo_data;
                                bdi_valid <= fifo_keep;
                                bdi_eot <= fifo_last;
                                bdi_eoi <= fifo_last;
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
