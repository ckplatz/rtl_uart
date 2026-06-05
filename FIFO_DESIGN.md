# UART with FIFO Buffers

## Overview
The UART module has been enhanced with 16-byte FIFO buffers for both the Tx (transmit) and Rx (receive) channels. This provides the following benefits:

- **Decoupling**: The UART I/O is now decoupled from application logic
- **Buffering**: Data can be queued without waiting for serial transmission/reception
- **Flow Control**: Status signals indicate when FIFOs are full or empty
- **Improved Throughput**: Multiple bytes can be queued for transmission

## Architecture

### Module Hierarchy
```
uart_top (Top-level controller)
├── baud_rate_generator (Baud clock generation - 9600 bps)
├── uart_rx (Serial receiver)
├── fifo (Rx FIFO buffer - 16 bytes)
├── uart_tx (Serial transmitter)
└── fifo (Tx FIFO buffer - 16 bytes)
```

## Pin Configuration
- **Clock**: Pin J16 (50 MHz)
- **Reset**: Active low reset
- **Rx**: Pin H13 (serial input)
- **Tx**: Pin F15 (serial output)

## Interface Signals

### Rx FIFO Interface
| Signal | Direction | Width | Description |
|--------|-----------|-------|-------------|
| `rx_data_out` | Out | 8 bits | Data read from Rx FIFO |
| `rx_valid` | Out | 1 bit | FIFO not empty - data available |
| `rx_full` | Out | 1 bit | FIFO full (always 0 for this design) |
| `rx_read_en` | In | 1 bit | Read enable - asserted to read data |
| `rx_fifo_count` | Out | 4 bits | Number of bytes in Rx FIFO (0-16) |

### Tx FIFO Interface
| Signal | Direction | Width | Description |
|--------|-----------|-------|-------------|
| `tx_data_in` | In | 8 bits | Data to write to Tx FIFO |
| `tx_write_en` | In | 1 bit | Write enable - asserted to queue data |
| `tx_ready` | Out | 1 bit | Tx FIFO not full - ready for data |
| `tx_full` | Out | 1 bit | Tx FIFO is full |
| `tx_fifo_count` | Out | 4 bits | Number of bytes queued in Tx FIFO (0-16) |

## Usage Examples

### Transmitting Data
```verilog
// Write a byte to Tx FIFO (when tx_ready is high)
if (tx_ready) begin
    tx_write_en = 1'b1;
    tx_data_in = 8'hAB;  // Data to send
end

// Monitor transmission queue
case (tx_fifo_count)
    4'd0: // Tx FIFO empty - all data sent
    4'd1 to 4'd15: // Data queued
    4'd16: // Tx FIFO full - wait before sending more
endcase
```

### Receiving Data
```verilog
// Read a byte from Rx FIFO (when rx_valid is high)
if (rx_valid) begin
    rx_read_en = 1'b1;
    received_byte = rx_data_out;
end

// Monitor received data queue
case (rx_fifo_count)
    4'd0: // No data received
    4'd1 to 4'd15: // Data waiting to be read
    4'd16: // Rx FIFO full
endcase
```

## FIFO Specifications

| Parameter | Value |
|-----------|-------|
| Data Width | 8 bits |
| Depth | 16 bytes |
| Clock Domain | Synchronous (50 MHz) |
| Type | Synchronous FIFO |

### FIFO Behavior
- **Write**: Data is written when `wr_en=1` and FIFO is not full
- **Read**: Data is read when `rd_en=1` and FIFO is not empty
- **Full**: When count reaches 16
- **Empty**: When count is 0
- **Simultaneous Read/Write**: Count remains unchanged

## Files Modified/Created

### New Files
- `rtl/fifo.v` - Generic synchronous FIFO module

### Modified Files
- `rtl/uart_top.v` - Updated to instantiate and integrate FIFOs

### Existing Files (Unchanged)
- `rtl/uart_rx.v` - Serial receiver FSM
- `rtl/uart_tx.v` - Serial transmitter FSM
- `rtl/baud_rate_generator.v` - Baud clock generator

## Design Notes

1. **Rx FIFO Overwrite**: The Rx FIFO write interface doesn't check the full flag, allowing hardware to overwrite old data if the FIFO is full. This prevents deadlock when data arrives faster than it's being read.

2. **Tx Flow Control**: The Tx FIFO is controlled by the `tx_write_en` signal. Applications must check `tx_ready` before writing.

3. **Automatic Transmission**: The Tx FIFO automatically pulls data and feeds it to uart_tx when data is available.

4. **Parameterized FIFO**: The FIFO module is parameterized with `DATA_WIDTH` and `FIFO_DEPTH`, allowing easy customization for different buffer sizes.

## Testing
The testbench (`sim/uart_tb.v`) can be updated to:
- Test FIFO write/read operations
- Verify buffering under high data rates
- Validate overflow/underflow behavior
