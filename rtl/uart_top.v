/*
 * UART Top Module
 * 
 * Cyclone II FPGA (EP2C5F256C8)
 * Clock: 50MHz at pin J16
 * Tx: F15
 * Rx: H13
 * Baud Rate: 9600 bps
 */

module uart_top (
    input clk_50m,      // 50MHz clock at J16
    input reset_n,      // Active low reset
    input rx,           // UART Rx at H13
    output tx,          // UART Tx at F15
    
    // Debug/Control signals (optional)
    output [7:0] rx_data_out,
    output rx_valid,
    input [7:0] tx_data_in,
    input tx_start_in
);

    // Generate baud clock
    wire baud_clk;
    baud_rate_generator baud_gen (
        .clk(clk_50m),
        .reset(reset_n),
        .baud_clk(baud_clk)
    );

    // UART Receiver
    wire [7:0] rx_data_internal;
    wire rx_ready;
    uart_rx uart_receiver (
        .clk(clk_50m),
        .reset(reset_n),
        .baud_clk(baud_clk),
        .rx_in(rx),
        .rx_data(rx_data_internal),
        .rx_ready(rx_ready)
    );

    // UART Transmitter
    uart_tx uart_transmitter (
        .clk(clk_50m),
        .reset(reset_n),
        .baud_clk(baud_clk),
        .tx_data(tx_data_in),
        .tx_start(tx_start_in),
        .tx_out(tx),
        .tx_ready()
    );

    // Connect internal signals to outputs
    assign rx_data_out = rx_data_internal;
    assign rx_valid = rx_ready;

endmodule
