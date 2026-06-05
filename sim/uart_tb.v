# UART Testbench
# Tests basic functionality of UART transmitter and receiver

`timescale 1ns / 1ps

module uart_top_tb;

    // Testbench signals
    reg clk_50m;
    reg reset_n;
    wire rx;
    wire tx;
    reg [7:0] tx_data_in;
    reg tx_start_in;
    wire [7:0] rx_data_out;
    wire rx_valid;

    // Instance of UART top module
    uart_top dut (
        .clk_50m(clk_50m),
        .reset_n(reset_n),
        .rx(rx),
        .tx(tx),
        .rx_data_out(rx_data_out),
        .rx_valid(rx_valid),
        .tx_data_in(tx_data_in),
        .tx_start_in(tx_start_in)
    );

    // Clock generation: 50 MHz
    initial begin
        clk_50m = 0;
        forever #10 clk_50m = ~clk_50m;  // 10 ns period = 100 MHz simulation clock
    end

    // Testbench stimulus
    initial begin
        // Initialize
        reset_n = 0;
        tx_data_in = 8'h00;
        tx_start_in = 0;
        #100;

        // Release reset
        reset_n = 1;
        #100;

        // Test: Send character 'A' (0x41) via transmitter
        tx_data_in = 8'h41;  // ASCII 'A'
        tx_start_in = 1;
        #20;
        tx_start_in = 0;

        // Wait for transmission to complete
        #1000000;  // Wait ~1ms for transmission

        // Test: Send character 'B' (0x42)
        tx_data_in = 8'h42;  // ASCII 'B'
        tx_start_in = 1;
        #20;
        tx_start_in = 0;

        // Wait for transmission to complete
        #1000000;

        $finish;
    end

    // Monitor signals
    initial begin
        $monitor("Time: %t, TX: %b, RX: %b, RX_Data: %h, RX_Valid: %b", 
                 $time, tx, rx, rx_data_out, rx_valid);
    end

endmodule
