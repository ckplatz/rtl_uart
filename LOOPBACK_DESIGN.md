# UART Loopback Control Module

## Overview
The loopback control module enables an internal UART loopback mechanism. When activated via the `loopback_en` pin, data received on the Rx FIFO is automatically routed to the Tx FIFO, creating an echo/loopback path without involving external circuitry.

## Features
- **External Enable Control**: Loopback is controlled by the `loopback_en` input pin
- **Automatic Data Routing**: When enabled, Rx FIFO output automatically feeds to Tx FIFO input
- **No External Data Path**: External Tx/Rx control signals are completely bypassed in loopback mode
- **Flow Control**: Loopback respects both Rx FIFO and Tx FIFO status (won't attempt to read from empty Rx or write to full Tx)
- **Combinational Logic**: High-speed data routing with no additional pipeline delays

## Module Hierarchy
```
uart_top
├── uart_loopback (New - Control logic)
├── rx_fifo
├── uart_rx
├── tx_fifo
└── uart_tx
```

## Pin/Signal Descriptions

### Loopback Control Module Interface

| Signal | Type | Width | Direction | Description |
|--------|------|-------|-----------|-------------|
| `clk` | Clock | 1 | In | System clock (50 MHz) |
| `reset` | Reset | 1 | In | Active-low asynchronous reset |
| `loopback_en` | Control | 1 | In | Enable loopback mode (1=enabled, 0=normal) |
| `rx_data` | Data | 8 | In | Data from Rx FIFO output |
| `rx_valid` | Status | 1 | In | Rx FIFO not empty (data available) |
| `rx_read_en` | Control | 1 | Out | Read enable for Rx FIFO |
| `tx_data` | Data | 8 | Out | Data to Tx FIFO input |
| `tx_write_en` | Control | 1 | Out | Write enable for Tx FIFO |
| `tx_ready` | Status | 1 | In | Tx FIFO not full (ready for data) |
| `ext_tx_data` | Data | 8 | In | External Tx data (normal mode) |
| `ext_tx_write_en` | Control | 1 | In | External Tx write enable (normal mode) |
| `ext_rx_read_en` | Control | 1 | In | External Rx read enable (normal mode) |

## Operating Modes

### Normal Mode (loopback_en = 0)
- External Tx/Rx interface is active
- Data flows: External → Tx FIFO → Uart TX → Serial line
- Data flows: Serial line → UART RX → Rx FIFO → External
- Internal loopback is disabled

### Loopback Mode (loopback_en = 1)
- External interface is bypassed
- Data flows: Rx FIFO → Tx FIFO → UART TX → Serial TX pin
- Received data on RX pin is buffered in Rx FIFO
- When Rx FIFO has data and Tx FIFO has space, data automatically flows

```
┌──────────────┐
│   UART RX    │
│   (Serial)   │
└──────┬───────┘
       │
       ▼
    ┌────────┐
    │ Rx     │
    │ FIFO   │
    │ (RX)   │
    └────┬───┘
         │ (loopback_en=1)
         ▼
    ┌────────────────┐
    │ uart_loopback  │
    │     module     │
    └────┬───────────┘
         │
         ▼
    ┌────────┐
    │ Tx     │
    │ FIFO   │
    │ (TX)   │
    └────┬───┘
         │
         ▼
    ┌──────────────┐
    │   UART TX    │
    │   (Serial)   │
    └──────────────┘
```

## Usage Examples

### Enabling Loopback (HDL)
```verilog
// In your testbench or control logic:
always @(posedge clk) begin
    loopback_en <= 1'b1;  // Enable loopback
    // Now any data received will be automatically echoed back
end
```

### Testing Loopback
```verilog
// Send a character to the UART RX:
// - UART RX pin receives serial data (e.g., 0xAB)
// - uart_rx converts to parallel and writes to Rx FIFO
// - uart_loopback module detects data in Rx FIFO
// - Rx FIFO is read, data flows to Tx FIFO
// - Tx FIFO feeds data to uart_tx
// - uart_tx converts to serial and outputs on TX pin
// Result: The same character is echoed back
```

### Disabling Loopback
```verilog
always @(posedge clk) begin
    loopback_en <= 1'b0;  // Disable loopback
    // Now normal external interface is active
end
```

## Functional Behavior

### When Loopback is Enabled (loopback_en = 1)

**Simultaneous Conditions:**
- `rx_valid = 1` (Rx FIFO has data)
- `tx_ready = 1` (Tx FIFO has space)

**Actions (all combinational):**
- `tx_write_en = 1` → Write to Tx FIFO
- `rx_read_en = 1` → Read from Rx FIFO
- `tx_data = rx_data` → Transfer current Rx data to Tx

**If Rx FIFO is empty:**
- `rx_valid = 0`
- No write to Tx FIFO (automatic flow control)

**If Tx FIFO is full:**
- `tx_ready = 0`
- No read from Rx FIFO (back-pressure applied)

### When Loopback is Disabled (loopback_en = 0)
- External signals `ext_tx_data` and `ext_tx_write_en` → Tx FIFO
- External signal `ext_rx_read_en` → Rx FIFO
- Loopback control signals are ignored

## FIFO Optimization Note

The FIFO module was optimized to provide **combinational read data output**. This ensures that:
1. Data is immediately available on the output port
2. No additional pipeline delays in loopback path
3. Real-time echo with minimal latency

Previously, read data was registered (synchronous output). The change to combinational output means:
- Read data changes on the same cycle as `rd_ptr` increments
- Better for loopback applications requiring minimal latency

## Application Scenarios

### 1. **Self-Test/Loopback Testing**
- Verify UART transmission chain works correctly
- No external loopback connector needed
- Useful during bring-up and debugging

### 2. **Debug Echo Server**
- Enable loopback to echo received data
- Helps verify serial communication works
- Simple way to test without host application

### 3. **Hardware Validation**
- Confirm Rx/Tx data paths are operational
- Validate FIFO buffering behavior
- Test baud rate accuracy with loopback

## Timing Characteristics

| Parameter | Value | Notes |
|-----------|-------|-------|
| Loopback Enable-to-Echo Latency | ~2 baud clocks | Rx FIFO write + Tx FIFO read + UART TX shift |
| Control Switching Time | 1 clock cycle | Mux switches between loopback/external |
| Data Path Delay | Combinational | No additional pipeline registers |

## Files Affected

### New Files
- `rtl/uart_loopback.v` - Loopback control multiplexer

### Modified Files
- `rtl/uart_top.v` - Integrated loopback module and multiplexing logic
- `rtl/fifo.v` - Changed to combinational read data output

### Unchanged Files
- `rtl/uart_rx.v`
- `rtl/uart_tx.v`
- `rtl/baud_rate_generator.v`

## Design Notes

1. **Flow Control**: The loopback respects FIFO status signals. It won't read from an empty Rx FIFO or write to a full Tx FIFO.

2. **Simultaneous Read/Write**: When both Rx and Tx FIFOs are ready (Rx has data, Tx has space), data transfers. Both read and write happen in the same cycle.

3. **No Busy-Wait**: The hardware handles all loopback logic. The external interface doesn't need to manage loopback handshaking.

4. **Seamless Switching**: Changing `loopback_en` immediately switches the data path in the next clock cycle.

## Verification Checklist

- [ ] Loopback enabled → Rx data appears in Tx FIFO
- [ ] Loopback enabled → External Tx writes are ignored
- [ ] Loopback enabled → External Rx reads are blocked
- [ ] Loopback disabled → Normal operation resumes
- [ ] Rx FIFO empty → No writes to Tx FIFO
- [ ] Tx FIFO full → No reads from Rx FIFO
- [ ] Multiple bytes loopback → All bytes transferred correctly
- [ ] Mode switching → Clean transition between loopback/normal
