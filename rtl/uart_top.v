/*
 * UART Top Module with Tx and Rx FIFOs
 * 
 * Cyclone II FPGA (EP2C5F256C8)
 * Clock: 50MHz at pin J16
 * Tx: F15
 * Rx: H13
 * Baud Rate: 9600 bps
 * 
 * Features:
 * - 16-byte Tx FIFO for buffering transmit data
 * - 16-byte Rx FIFO for buffering received data
 */

module uart_top (
    input clk_50m,      // 50MHz clock at J16
    input reset_n,      // Active low reset at E16
    input rx,           // UART Rx at H13
    output tx,          // UART Tx at F15
    
    // Rx FIFO Interface
    output [7:0] rx_data_out,      // Data read from Rx FIFO
    output rx_valid,               // Data available in Rx FIFO (not empty)
    output rx_full,                // Rx FIFO is full
    input rx_read_en,              // Read enable for Rx FIFO (external)
    output [3:0] rx_fifo_count,    // Number of bytes in Rx FIFO
    
    // Tx FIFO Interface
    input [7:0] tx_data_in,        // Data write to Tx FIFO (external)
    input tx_write_en,             // Write enable for Tx FIFO (external)
    output tx_ready,               // Tx FIFO is not full
    output tx_full,                // Tx FIFO is full
    output [3:0] tx_fifo_count,    // Number of bytes in Tx FIFO
    
    // Loopback Control
    input loopback_en              // Enable internal Rx-to-Tx loopback at D16
);

    // Generate baud clock
    wire baud_clk;
    baud_rate_generator baud_gen (
        .clk(clk_50m),
        .reset(reset_n),
        .baud_clk(baud_clk)
    );

    // ========== RX FIFO ==========
    wire [7:0] rx_data_from_uart;
    wire rx_ready_from_uart;
    wire rx_fifo_empty;
    
    fifo #(
        .DATA_WIDTH(8),
        .FIFO_DEPTH(16)
    ) rx_fifo (
        .clk(clk_50m),
        .reset(reset_n),
        .wr_en(rx_ready_from_uart),        // Write when UART has data
        .wr_data(rx_data_from_uart),       // Data from UART Rx
        .full(),                           // Not used (UART can overwrite)
        .wr_count(),                       // Not used
        .rd_en(rx_read_en_internal),       // Read from loopback or external interface
        .rd_data(rx_data_out),             // Output data
        .empty(rx_fifo_empty),
        .rd_count(rx_fifo_count)
    );

    // UART Receiver
    uart_rx uart_receiver (
        .clk(clk_50m),
        .reset(reset_n),
        .baud_clk(baud_clk),
        .rx_in(rx),
        .rx_data(rx_data_from_uart),
        .rx_ready(rx_ready_from_uart)
    );

    // ========== LOOPBACK CONTROL ==========
    wire [7:0] tx_data_loopback;
    wire tx_write_en_loopback;
    wire rx_read_en_internal;
    
    uart_loopback loopback_ctrl (
        .clk(clk_50m),
        .reset(reset_n),
        .loopback_en(loopback_en),
        .rx_data(rx_data_out),
        .rx_valid(rx_valid),
        .rx_read_en(rx_read_en_internal),
        .tx_data(tx_data_loopback),
        .tx_write_en(tx_write_en_loopback),
        .tx_ready(tx_ready),
        .ext_tx_data(tx_data_in),
        .ext_tx_write_en(tx_write_en),
        .ext_rx_read_en(rx_read_en)
    );

    // ========== TX FIFO ==========
    wire [7:0] tx_data_from_fifo;
    wire tx_fifo_empty;
    wire tx_fifo_full;
    
    fifo #(
        .DATA_WIDTH(8),
        .FIFO_DEPTH(16)
    ) tx_fifo (
        .clk(clk_50m),
        .reset(reset_n),
        .wr_en(tx_write_en_loopback),      // Write from loopback or external interface
        .wr_data(tx_data_loopback),        // Data to transmit
        .full(tx_fifo_full),
        .wr_count(tx_fifo_count),
        .rd_en(tx_start),                  // Read when UART starts transmission
        .rd_data(tx_data_from_fifo),       // Data to UART Tx
        .empty(tx_fifo_empty),
        .rd_count()                        // Not used
    );

    // UART Transmitter
    wire tx_start;
    wire tx_uart_ready;
    
    uart_tx uart_transmitter (
        .clk(clk_50m),
        .reset(reset_n),
        .baud_clk(baud_clk),
        .tx_data(tx_data_from_fifo),
        .tx_start(tx_start),
        .tx_out(tx),
        .tx_ready(tx_uart_ready)
    );

    // Tx FIFO control: Start transmission when FIFO has data and UART is ready
    assign tx_start = !tx_fifo_empty && tx_uart_ready;

    // Output signals
    assign rx_valid = !rx_fifo_empty;      // Data available (FIFO not empty)
    assign rx_full = 1'b0;                 // Rx FIFO usually not full due to overwrite
    assign tx_ready = !tx_fifo_full;       // Ready to accept new data (FIFO not full)
    assign tx_full = tx_fifo_full;

endmodule
