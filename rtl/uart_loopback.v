/*
 * UART Loopback Control Module
 * 
 * Implements internal loopback functionality where received data
 * from Rx FIFO is automatically fed to Tx FIFO when enabled.
 * 
 * When disabled: Normal external interface operation
 * When enabled: Rx FIFO output → Tx FIFO input (internal loopback)
 */

module uart_loopback (
    input clk,
    input reset,
    input loopback_en,           // External loopback enable
    
    // Rx FIFO signals
    input [7:0] rx_data,         // Data from Rx FIFO
    input rx_valid,              // Rx FIFO has data
    output reg rx_read_en,       // Rx FIFO read enable
    
    // Tx FIFO signals
    output reg [7:0] tx_data,    // Data to Tx FIFO
    output reg tx_write_en,      // Tx FIFO write enable
    input tx_ready,              // Tx FIFO not full
    
    // External interface signals
    input [7:0] ext_tx_data,     // External Tx data
    input ext_tx_write_en,       // External Tx write enable
    input ext_rx_read_en         // External Rx read enable
);

    always @(*) begin
        if (loopback_en) begin
            // Loopback mode: Connect Rx FIFO to Tx FIFO
            tx_data = rx_data;
            tx_write_en = rx_valid && tx_ready;  // Write when Rx has data and Tx ready
            rx_read_en = rx_valid && tx_ready;   // Read when both Rx has data and Tx ready
            
            // External interface is disabled in loopback mode
            // (ext_rx_read_en and ext_tx_write_en are ignored)
        end
        else begin
            // Normal mode: External interface
            tx_data = ext_tx_data;
            tx_write_en = ext_tx_write_en;
            rx_read_en = ext_rx_read_en;
        end
    end

endmodule
