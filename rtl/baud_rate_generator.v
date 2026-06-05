/*
 * Baud Rate Generator for UART
 * 
 * Generates the baud clock from the system clock
 * For 50MHz clock and 9600 bps: divisor = 50,000,000 / (9600 * 16) = 325
 */

module baud_rate_generator (
    input clk,
    input reset,
    output reg baud_clk
);

    parameter CLK_FREQ = 50_000_000;  // 50 MHz
    parameter BAUD_RATE = 9600;
    
    // Divisor = CLK_FREQ / (BAUD_RATE * 16)
    // For 50MHz and 9600 bps: divisor = 325
    localparam DIVISOR = CLK_FREQ / (BAUD_RATE * 16);
    localparam DIVISOR_WIDTH = $clog2(DIVISOR);
    
    reg [DIVISOR_WIDTH-1:0] counter;
    
    always @(posedge clk or negedge reset) begin
        if (!reset) begin
            counter <= 'd0;
            baud_clk <= 1'b0;
        end
        else begin
            if (counter == (DIVISOR - 1)) begin
                counter <= 'd0;
                baud_clk <= ~baud_clk;
            end
            else begin
                counter <= counter + 1'b1;
            end
        end
    end

endmodule
