# UART with Loopback - Quick Reference

## What Was Added

A complete internal UART loopback mechanism has been implemented with the following components:

### New Module: `uart_loopback.v`
- **Purpose**: Multiplexer that routes data between Rx→Tx or external interface
- **Key Feature**: Single control pin `loopback_en` switches between modes
- **Logic**: Combinational routing (no pipeline delays)

### Updated Module: `uart_top.v`
- **New Port**: `loopback_en` (input)
- **Integration**: Loopback module sits between Rx FIFO and Tx FIFO
- **Flow Control**: Automatic handling of FIFO full/empty status

### Enhanced Module: `fifo.v`
- **Improvement**: Changed read data to combinational output
- **Benefit**: Data immediately available (no 1-cycle latency)
- **Impact**: Better performance for loopback application

## Pin Assignment

```
UART Top Module Ports:
├── Clock & Reset
│   ├── clk_50m     : Clock input (50 MHz)
│   └── reset_n     : Active-low reset
├── Serial I/O
│   ├── rx          : Serial receive (H13)
│   └── tx          : Serial transmit (F15)
├── Rx FIFO Interface
│   ├── rx_data_out : 8-bit data
│   ├── rx_valid    : Data available flag
│   ├── rx_read_en  : Read control
│   └── rx_fifo_count : Occupancy (0-16)
├── Tx FIFO Interface
│   ├── tx_data_in  : 8-bit data
│   ├── tx_write_en : Write control
│   ├── tx_ready    : Not full flag
│   └── tx_fifo_count : Occupancy (0-16)
└── Loopback Control
    └── loopback_en : Enable internal loopback (NEW)
```

## Basic Operation

### Entering Loopback Mode
```verilog
loopback_en = 1'b1;
// Received data now automatically echoes back
```

### Exiting Loopback Mode
```verilog
loopback_en = 1'b0;
// Normal external interface active
```

## Data Flow Comparison

### Normal Mode (loopback_en = 0)
```
Application Code
    ↓ (tx_data_in, tx_write_en)
Tx FIFO
    ↓
UART TX
    ↓
Serial Line (TX pin)

Serial Line (RX pin)
    ↓
UART RX
    ↓
Rx FIFO
    ↓ (rx_data_out, rx_read_en)
Application Code
```

### Loopback Mode (loopback_en = 1)
```
Serial Line (RX pin)
    ↓
UART RX
    ↓
Rx FIFO ──────┐
              │ uart_loopback module
              └──→ Tx FIFO
                   ↓
                UART TX
                   ↓
            Serial Line (TX pin)
```

## Key Characteristics

| Aspect | Value |
|--------|-------|
| Loopback Enable Signal | `loopback_en` (1-bit) |
| Switching Latency | 1 clock cycle |
| Data Path Latency | ~2 baud clocks |
| Flow Control | Automatic (respects FIFO status) |
| Logic Type | Combinational routing |
| FIFO Depth | 16 bytes (Rx) + 16 bytes (Tx) |

## Testing Loopback

### Simulation Test
```verilog
initial begin
    loopback_en = 1'b1;  // Enable loopback
    
    // Simulate receiving a character on RX pin
    rx = 1'b0;  // Start bit
    #(baud_period);
    rx = 1'b1;  // Bit 0
    // ... send all 8 data bits
    rx = 1'b1;  // Stop bit
    
    // Character should appear on TX pin and Tx FIFO
    // Wait and verify echoed data
end
```

### Hardware Test (No Tools Needed)
1. Tie RX and TX pins together externally
2. Set `loopback_en = 1` (via your control interface)
3. Send a character from a terminal
4. Receive the same character echoed back
5. Verify in terminal or with oscilloscope

## Verification Points

✓ **Loopback enabled**: Data flows Rx FIFO → Tx FIFO  
✓ **Loopback disabled**: Normal external interface works  
✓ **Flow control**: FIFO full/empty properly respected  
✓ **Data integrity**: No data corruption during loopback  
✓ **Mode switching**: Clean transitions between modes  
✓ **Multiple bytes**: Extended sequences loopback correctly  

## Common Issues & Solutions

| Issue | Cause | Solution |
|-------|-------|----------|
| No loopback data appears | `loopback_en` not set to 1 | Verify enable pin state |
| Data corrupted | Flow control timing issue | Check FIFO status signals |
| Mode switch fails | Improper reset sequencing | Assert reset_n during mode change |
| Latency too high | Old FIFO (synchronous read) | Confirm fifo.v has combinational rd_data |

## Related Documentation

- [FIFO_DESIGN.md](FIFO_DESIGN.md) - FIFO buffer architecture
- [LOOPBACK_DESIGN.md](LOOPBACK_DESIGN.md) - Detailed loopback design
- [README.md](README.md) - Project overview
