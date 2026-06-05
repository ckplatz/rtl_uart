# RTL UART Project for Cyclone II FPGA

This is a complete Quartus II Verilog RTL project for a UART (Universal Asynchronous Receiver/Transmitter) targeting the Cyclone II FPGA (EP2C5F256C8).

## Project Specifications

- **FPGA Device**: Altera Cyclone II (EP2C5F256C8)
- **Input Clock**: 50 MHz at pin J16
- **Baud Rate**: 9600 bps
- **Data Format**: 8 data bits, 1 stop bit, no parity
- **Bit Order**: LSB (Least Significant Bit) first

## Pin Assignments

| Signal | Pin | Type | Description |
|--------|-----|------|-------------|
| clk_50m | J16 | Input | 50 MHz system clock |
| rx | H13 | Input | UART Receiver input |
| tx | F15 | Output | UART Transmitter output |
| reset_n | E16 | Input | Active-low reset (optional) |

## Project Structure

```
rtl_uart/
├── rtl/                          # Verilog RTL source files
│   ├── uart_top.v               # Top-level UART module
│   ├── uart_tx.v                # UART Transmitter (8-bit, 1 stop bit)
│   ├── uart_rx.v                # UART Receiver (8-bit, 1 stop bit)
│   └── baud_rate_generator.v    # Baud rate clock generator (9600 bps)
├── constraints/
│   └── rtl_uart.qsf             # Pin assignment constraints
├── sim/
│   └── uart_tb.v                # Testbench for UART
├── quartus_project.qsf          # Quartus II project settings
├── rtl_uart.qpf                 # Quartus II project file
└── README.md                     # This file
```

## Baud Rate Calculation

For 9600 bps with a 50 MHz clock:
- **Divisor** = 50,000,000 / (9600 × 16) = 325

The baud rate generator divides the 50 MHz clock by 325 and produces a clock at 9600 × 16 = 153.6 kHz. The UART sampler then uses this clock with 16 samples per bit for reliable data sampling.

## Module Descriptions

### uart_top.v (Top Module)
- Instantiates baud rate generator, transmitter, and receiver
- Provides interface signals for data transmission/reception
- Port mappings:
  - `clk_50m`: 50 MHz system clock
  - `reset_n`: Active-low reset signal
  - `rx`: Serial receive input
  - `tx`: Serial transmit output
  - `rx_data_out`: Received 8-bit data (debug output)
  - `rx_valid`: Receive data valid signal (debug output)
  - `tx_data_in`: 8-bit data to transmit (debug input)
  - `tx_start_in`: Start transmission signal (debug input)

### baud_rate_generator.v
- Generates the base baud clock (153.6 kHz for 9600 bps)
- Frequency divisor calculated as: `CLK_FREQ / (BAUD_RATE × 16)`
- Outputs a 50% duty cycle clock signal

### uart_tx.v (Transmitter)
- FSM-based design with states: IDLE, START_BIT, DATA_BITS, STOP_BIT
- Transmits data with 16 samples per bit for timing accuracy
- Outputs idle-high (high when not transmitting)
- `tx_ready` signal indicates when transmitter is ready for new data

### uart_rx.v (Receiver)
- FSM-based design with states: IDLE, START_BIT, DATA_BITS, STOP_BIT
- Samples input 16 times per bit, reading at the center sample (bit 7)
- Detects start bit on falling edge of rx line
- `rx_ready` signal indicates when data has been received

## How to Use in Quartus II

### 1. Create a New Project
```
1. File → New Project Wizard
2. Choose project directory
3. Add existing files:
   - rtl/uart_top.v
   - rtl/uart_tx.v
   - rtl/uart_rx.v
   - rtl/baud_rate_generator.v
4. Set Device: EP2C5F256C8
5. Set Top-level Entity: uart_top
```

### 2. Apply Pin Assignments
```
1. Assignments → Device...
2. Select Cyclone II / EP2C5F256C8
3. Assignments → Import Assignments... (select constraints/rtl_uart.qsf)
   OR manually assign pins:
   - Pin J16 → clk_50m
   - Pin H13 → rx
   - Pin F15 → tx
   - Pin E16 → reset_n (optional)
```

### 3. Compile
```
1. Processing → Start Compilation
2. Wait for compilation to complete
3. Check for errors in the Messages window
```

### 4. Program FPGA
```
1. Tools → Programmer
2. Select your JTAG programmer
3. Select the generated .sof or .rbf file
4. Click Start
```

## Simulation

To simulate the UART design:

```bash
# Using ModelSim (if installed with Quartus II)
1. Tools → Run Simulation Tool → RTL Simulation
2. Select sim/uart_tb.v as the testbench
3. Run the simulation for ~2ms to see data transmission
```

### Expected Simulation Output
- Transmitter outputs serial data (LSB first)
- Receiver detects start bit and samples data bits
- Each bit period takes 16 baud clock cycles (325 system clock cycles)

## Timing Information

- **Bit Period**: 1/9600 = 104.17 µs
- **Baud Clock Period**: 1/153.6 = 6.51 µs
- **System Clock Period**: 1/50M = 20 ns

## Testing Notes

1. **Loopback Test**: Connect TX (F15) to RX (H13) for loopback testing
2. **RS-232 Interface**: Add level shifter (MAX232) for RS-232 signaling if needed
3. **Default Idle Level**: TX output is high when idle (standard UART behavior)

## Customization

To modify the baud rate or clock frequency:

1. Edit `baud_rate_generator.v`:
   ```verilog
   parameter CLK_FREQ = 50_000_000;  // Change if clock frequency differs
   parameter BAUD_RATE = 9600;       // Change to desired baud rate
   ```
   
2. New divisor will be calculated automatically

## References

- Altera Cyclone II Device Datasheet
- UART Protocol Standards (RS-232)
- Quartus II User Guide

## License

This project is provided as a reference design for educational and commercial use.