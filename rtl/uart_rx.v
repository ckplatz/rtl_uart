/*
 * UART Receiver
 * 
 * Receives serial data and outputs parallel data
 * Configuration: 8 data bits, 1 stop bit, no parity, LSB first
 */

module uart_rx (
    input clk,
    input reset,
    input baud_clk,
    input rx_in,
    output reg [7:0] rx_data,
    output reg rx_ready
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
    reg rx_in_sync, rx_in_prev;

    // Synchronize input
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            rx_in_sync <= 1'b1;
            rx_in_prev <= 1'b1;
        end
        else begin
            rx_in_sync <= rx_in;
            rx_in_prev <= rx_in_sync;
        end
    end

    // FSM
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            state <= IDLE;
            bit_count <= 4'd0;
            sample_count <= 4'd0;
            shift_reg <= 8'd0;
            rx_data <= 8'd0;
            rx_ready <= 1'b0;
        end
        else begin
            state <= next_state;
            
            case (state)
                IDLE: begin
                    rx_ready <= 1'b0;
                    bit_count <= 4'd0;
                    sample_count <= 4'd0;
                end
                
                START_BIT: begin
                    if (baud_clk) begin
                        sample_count <= sample_count + 1'b1;
                        if (sample_count == 4'd15) begin
                            sample_count <= 4'd0;
                            bit_count <= 4'd0;
                        end
                    end
                end
                
                DATA_BITS: begin
                    if (baud_clk) begin
                        sample_count <= sample_count + 1'b1;
                        if (sample_count == 4'd7) begin
                            shift_reg[bit_count] <= rx_in_sync;
                        end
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
                    if (baud_clk) begin
                        sample_count <= sample_count + 1'b1;
                        if (sample_count == 4'd15) begin
                            sample_count <= 4'd0;
                            rx_data <= shift_reg;
                            rx_ready <= 1'b1;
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
                if (!rx_in_prev && rx_in_sync) begin  // Rising edge detection (inverted for start bit)
                    // Actually looking for falling edge (start bit is low)
                end
                // Start bit is when rx goes low
                if (!rx_in_sync) begin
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

endmodule
