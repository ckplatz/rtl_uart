`timescale 1ns / 1ps

module uart_top_tb;

    // Testbench signals
    reg clk_50m;
    reg reset_n;
    wire rx;
    wire tx;
    
    // Rx FIFO Interface
    wire [7:0] rx_data_out;
    wire rx_valid;
    wire rx_full;
    reg rx_read_en;
    wire [3:0] rx_fifo_count;
    
    // Tx FIFO Interface
    reg [7:0] tx_data_in;
    reg tx_write_en;
    wire tx_ready;
    wire tx_full;
    wire [3:0] tx_fifo_count;
    
    // Loopback Control
    reg loopback_en;

    // Loop variables for tasks
    integer i, j;
    
    // Test counters
    reg [7:0] test_byte;

    // Instance of UART top module
    uart_top dut (
        .clk_50m(clk_50m),
        .reset_n(reset_n),
        .rx(rx),
        .tx(tx),
        .rx_data_out(rx_data_out),
        .rx_valid(rx_valid),
        .rx_full(rx_full),
        .rx_read_en(rx_read_en),
        .rx_fifo_count(rx_fifo_count),
        .tx_data_in(tx_data_in),
        .tx_write_en(tx_write_en),
        .tx_ready(tx_ready),
        .tx_full(tx_full),
        .tx_fifo_count(tx_fifo_count),
        .loopback_en(loopback_en)
    );

    // External loopback: Connect DUT's TX back to RX for normal mode testing
    // (In loopback mode, we test the internal loopback)
    assign rx = tx;

    // Clock generation: 50 MHz (20ns period)
    always #10 clk_50m = ~clk_50m;  

    // Task to write a byte to Tx FIFO
    task tx_write_byte(input [7:0] data);
        begin
            @(posedge clk_50m);
            if (tx_ready) begin
                tx_data_in = data;
                tx_write_en = 1;
                @(posedge clk_50m);
                tx_write_en = 0;
            end
            else begin
                $display("ERROR: Tx FIFO full, cannot write 0x%02h", data);
            end
        end
    endtask

    // Task to read a byte from Rx FIFO
    task rx_read_byte(output [7:0] data);
        begin
            if (rx_valid) begin
                @(posedge clk_50m);
                rx_read_en = 1;
                data = rx_data_out;
                @(posedge clk_50m);
                rx_read_en = 0;
            end
            else begin
                data = 8'h00;
                $display("ERROR: Rx FIFO empty, cannot read");
            end
        end
    endtask

    // Task to wait for Rx FIFO to have data
    task wait_rx_data;
        begin
            @(posedge rx_valid);
        end
    endtask

    // Task to write multiple bytes to Tx FIFO
    task tx_write_multiple(input [7:0] start_byte, input [3:0] count);
        begin
            for (j = 0; j < count; j = j + 1) begin
                tx_write_byte(start_byte + j);
                repeat(2) @(posedge clk_50m);
            end
        end
    endtask

    // Task to read multiple bytes from Rx FIFO
    task rx_read_multiple(input [3:0] count);
        reg [7:0] read_data;
        begin
            for (j = 0; j < count; j = j + 1) begin
                if (rx_valid) begin
                    rx_read_byte(read_data);
                    $display("  [%0d] Read: 0x%02h", j, read_data);
                end
                else begin
                    $display("  [%0d] FIFO empty, waiting...", j);
                    wait_rx_data();
                    rx_read_byte(read_data);
                    $display("  [%0d] Read: 0x%02h", j, read_data);
                end
                repeat(10) @(posedge clk_50m);
            end
        end
    endtask

    // Testbench stimulus
    initial begin
        // Initialize signals
        clk_50m = 0;
        reset_n = 0;
        tx_data_in = 8'h00;
        tx_write_en = 0;
        rx_read_en = 0;
        loopback_en = 0;
        
        // Hold reset for 200ns
        #200;
        @(posedge clk_50m);
        reset_n = 1;
        
        $display("\n========================================");
        $display("   UART with FIFO and Loopback Test    ");
        $display("========================================\n");

        // Wait for system to settle
        repeat(5) @(posedge clk_50m);

        // ==========================================
        // TEST 1: Basic Single Byte Transmission
        // ==========================================
        $display("TEST 1: Single Byte Transmission (Normal Mode)");
        $display("  Transmitting: 0x41 ('A')");
        tx_write_byte(8'h41);
        
        // Wait for byte to be transmitted and received
        repeat(2000) @(posedge clk_50m);
        
        if (rx_valid) begin
            $display("  Received: 0x%02h (%s)", rx_data_out, rx_data_out == 8'h41 ? "PASS" : "FAIL");
            rx_read_en = 1;
            @(posedge clk_50m);
            rx_read_en = 0;
        end
        repeat(10) @(posedge clk_50m);

        // ==========================================
        // TEST 2: FIFO Multiple Bytes (Normal Mode)
        // ==========================================
        $display("\nTEST 2: FIFO Multiple Bytes (Normal Mode)");
        $display("  Writing 4 bytes: 0x42, 0x43, 0x44, 0x45");
        tx_write_multiple(8'h42, 4);
        
        // Wait for transmission and reception
        repeat(3000) @(posedge clk_50m);
        
        $display("  Reading received bytes:");
        rx_read_multiple(4);
        repeat(10) @(posedge clk_50m);

        // ==========================================
        // TEST 3: FIFO Full Condition
        // ==========================================
        $display("\nTEST 3: FIFO Full Condition");
        $display("  Attempting to fill Tx FIFO (16 bytes max)...");
        
        for (i = 0; i < 16; i = i + 1) begin
            if (tx_ready) begin
                tx_write_byte(8'h50 + i);  // 0x50-0x5F
                repeat(2) @(posedge clk_50m);
            end
        end
        
        $display("  Tx FIFO Count: %0d", tx_fifo_count);
        $display("  Tx FIFO Full flag: %b", tx_full);
        
        // Wait for all transmissions to complete
        repeat(5000) @(posedge clk_50m);
        
        $display("  Rx FIFO Count: %0d", rx_fifo_count);
        repeat(10) @(posedge clk_50m);

        // ==========================================
        // TEST 4: Loopback Mode - Single Byte
        // ==========================================
        $display("\nTEST 4: Loopback Mode - Single Byte");
        $display("  Enabling loopback (loopback_en = 1)");
        loopback_en = 1;
        repeat(10) @(posedge clk_50m);
        
        $display("  Transmitting byte via loopback: 0x61 ('a')");
        tx_write_byte(8'h61);
        
        // In loopback mode, data should appear in Tx FIFO which goes to TX and back to RX
        repeat(2000) @(posedge clk_50m);
        
        if (rx_valid) begin
            $display("  Received (loopback): 0x%02h (%s)", rx_data_out, 
                     rx_data_out == 8'h61 ? "PASS" : "FAIL");
            rx_read_en = 1;
            @(posedge clk_50m);
            rx_read_en = 0;
        end
        repeat(10) @(posedge clk_50m);

        // ==========================================
        // TEST 5: Loopback Mode - Multiple Bytes
        // ==========================================
        $display("\nTEST 5: Loopback Mode - Multiple Bytes");
        $display("  Writing 5 bytes via loopback: 0x62-0x66 ('b'-'f')");
        tx_write_multiple(8'h62, 5);
        
        // In loopback mode, bytes should loop through Rx FIFO
        repeat(3500) @(posedge clk_50m);
        
        $display("  Reading loopback bytes:");
        rx_read_multiple(5);
        repeat(10) @(posedge clk_50m);

        // ==========================================
        // TEST 6: Mode Switch - Loopback to Normal
        // ==========================================
        $display("\nTEST 6: Mode Switch - Loopback to Normal");
        loopback_en = 0;
        $display("  Disabled loopback (loopback_en = 0)");
        repeat(10) @(posedge clk_50m);
        
        $display("  Normal mode: Transmitting 0x71 ('q')");
        tx_write_byte(8'h71);
        
        repeat(2000) @(posedge clk_50m);
        
        if (rx_valid) begin
            $display("  Received (normal): 0x%02h (%s)", rx_data_out, 
                     rx_data_out == 8'h71 ? "PASS" : "FAIL");
            rx_read_en = 1;
            @(posedge clk_50m);
            rx_read_en = 0;
        end
        repeat(10) @(posedge clk_50m);

        // ==========================================
        // TEST 7: FIFO Empty/Full Status
        // ==========================================
        $display("\nTEST 7: FIFO Status Signals");
        $display("  Initial state:");
        $display("    Rx FIFO Count: %0d (expected 0)", rx_fifo_count);
        $display("    Tx FIFO Count: %0d (expected 0)", tx_fifo_count);
        $display("    Rx Full: %b (expected 0)", rx_full);
        $display("    Tx Ready: %b (expected 1)", tx_ready);
        
        $display("\n========================================");
        $display("   All Tests Complete                  ");
        $display("========================================\n");
        
        $finish;
    end

    // Monitor - Display transactions at clock edges
    always @(posedge clk_50m) begin
        if (tx_write_en) begin
            $display("[%t] Tx FIFO Write: 0x%02h, Count: %0d, Ready: %b", 
                     $time, tx_data_in, tx_fifo_count, tx_ready);
        end
        
        if (rx_read_en && rx_valid) begin
            $display("[%t] Rx FIFO Read:  0x%02h, Count: %0d, Valid: %b", 
                     $time, rx_data_out, rx_fifo_count, rx_valid);
        end
    end
    
    // Monitor loopback changes
    always @(loopback_en) begin
        if (loopback_en)
            $display("[%t] LOOPBACK MODE ENABLED", $time);
        else
            $display("[%t] LOOPBACK MODE DISABLED", $time);
    end

endmodule