/*
 * UART Transmitter
 * 
 * Transmits parallel data as serial output
 * Configuration: 8 data bits, 1 stop bit, no parity, LSB first
 */

module uart_tx (
    input clk,
    input reset,
    input baud_clk,
    input [7:0] tx_data,
    input tx_start,
    output reg tx_out,
    output reg tx_ready
);

    // FSM states
    localparam IDLE = 3'd0;
    localparam START_BIT = 3'd1;
    localparam DATA_BITS = 3'd2;
    localparam STOP_BIT = 3'd3;

    reg [2:0] state, next_state;
    reg [3:0] bit_count;
    reg [3:0] sample_count;
    reg [7:0] shift_reg;

    // FSM
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            state <= IDLE;
            tx_out <= 1'b1;
            //tx_ready <= 1'b1;
            bit_count <= 4'd0;
            sample_count <= 4'd0;
            shift_reg <= 8'd0;
        end
        else begin
            state <= next_state;
            
            case (state)
                IDLE: begin
                    tx_out <= 1'b1;
                    if (tx_start && tx_ready) begin
                        shift_reg <= tx_data;
                    end
                end
                
                START_BIT: begin
                    tx_out <= 1'b0;  // Start bit is low
                    if (baud_clk) begin
                        sample_count <= sample_count + 1'b1;
                        if (sample_count == 4'd15) begin
                            sample_count <= 4'd0;
                            bit_count <= 4'd0;
                        end
                    end
                end
                
                DATA_BITS: begin
                    tx_out <= shift_reg[bit_count];
                    if (baud_clk) begin
                        sample_count <= sample_count + 1'b1;
                        if (sample_count == 4'd15) begin
                            sample_count <= 4'd0;
                            if (bit_count == 4'd7) begin
                                bit_count <= 4'd0;
                            end
                            else begin
                                bit_count <= bit_count + 1'b1;
                            end
                        end
                    end
                end
                
                STOP_BIT: begin
                    tx_out <= 1'b1;  // Stop bit is high
                    if (baud_clk) begin
                        sample_count <= sample_count + 1'b1;
                        if (sample_count == 4'd15) begin
                            sample_count <= 4'd0;
                        end
                    end
                end
            endcase
        end
    end

    // Next state logic
    always @(*) begin
        next_state = state;
        
        case (state)
            IDLE: begin
                if (tx_start) begin
                    next_state = START_BIT;
                end
            end
            
            START_BIT: begin
                if (sample_count == 4'd15) begin
                    next_state = DATA_BITS;
                end
            end
            
            DATA_BITS: begin
                if ((bit_count == 4'd7) && (sample_count == 4'd15)) begin
                    next_state = STOP_BIT;
                end
            end
            
            STOP_BIT: begin
                if (sample_count == 4'd15) begin
                    next_state = IDLE;
                end
            end
        endcase
    end

    // tx_ready flag
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            tx_ready <= 1'b1;
        end
        else begin
            if (tx_start && (state == IDLE)) begin
                tx_ready <= 1'b0;
            end
            else if ((state == STOP_BIT) && (sample_count == 4'd15)) begin
                tx_ready <= 1'b1;
            end
        end
    end

endmodule
