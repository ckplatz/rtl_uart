# Quick Start Guide - RTL UART for Cyclone II FPGA

## Prerequisites
- Quartus II 13.1 or later (supports Cyclone II)
- FPGA development board with Cyclone II (EP2C5F256C8)
- JTAG programmer cable
- Terminal emulator (e.g., PuTTY, minicom, Arduino IDE Serial Monitor)

## Step 1: Open Project in Quartus II

1. Launch Quartus II
2. Click **File → Open Project**
3. Navigate to `/rtl_uart` directory
4. Select `rtl_uart.qpf` and click **Open**

## Step 2: Verify Project Configuration

1. Click **Assignments → Device**
2. Confirm the device is set to:
   - Family: **Cyclone II**
   - Specific Device: **EP2C5F256C8**
   - Package: **FBGA**
   - Pin Count: **256**
3. Click **OK**

## Step 3: Verify Pin Assignments

1. Click **Assignments → Import Assignments**
2. Select `constraints/rtl_uart.qsf`
3. Click **OK**

Or manually verify pins in **Assignments → Pin Planner**:
- J16 → clk_50m (clock input)
- H13 → rx (UART receive)
- F15 → tx (UART transmit)
- E16 → reset_n (reset input, optional)

## Step 4: Analyze Design

1. Click **Processing → Analyze & Elaborate**
2. Review any warnings in the Messages window
3. Fix any syntax errors if present

## Step 5: Compile Project

1. Click **Processing → Start Compilation**
2. Wait for compilation to complete
3. Check the Messages window for errors or warnings
4. Successful message: "Full Compilation was successful. 0 errors, X warnings"

## Step 6: Generate Programmer File

1. After successful compilation, Quartus automatically generates:
   - `.sof` file (SRAM Object File) - for JTAG programming
   - `.rbf` file (Raw Binary File) - for Flash programming
2. Files are located in `output_files/` directory

## Step 7: Program FPGA

### Using JTAG (temporary programming):
1. Connect JTAG programmer to PC and FPGA board
2. Click **Tools → Programmer**
3. Click **Hardware Setup**
4. Select your JTAG programmer from the list and click **OK**
5. Click **Add File**
6. Navigate to `output_files/` and select `.sof` file
7. Click **Start** to program the FPGA

### Using Flash (permanent programming):
1. Follow steps 1-4 above
2. Click **Add File** and select `.rbf` file
3. Click **Program/Configure** option for the file
4. Click **Start**

## Step 8: Test the UART

### Hardware Testing:
1. Connect serial cable to pins H13 (RX) and F15 (TX)
2. Add MAX232 or similar level shifter for RS-232 compatibility
3. Open terminal emulator:
   - Baud: 9600
   - Data bits: 8
   - Stop bits: 1
   - Parity: None
   - Flow control: None
4. Send/receive characters

### Loopback Testing:
1. Jumper pins F15 (TX) and H13 (RX) together on the FPGA board
2. Send data - it should echo back
3. If echoing works, both TX and RX are functioning

## Troubleshooting

| Problem | Solution |
|---------|----------|
| Device not recognized | Check JTAG cable, power, board configuration |
| Compilation errors | Verify all .v files are in the `rtl/` directory |
| Wrong pins assigned | Re-import `constraints/rtl_uart.qsf` |
| No UART communication | Check pin connections, baud rate settings, level shifting |
| Data corruption | Verify 50MHz clock is stable and proper termination |

## File References

- **Main RTL**: `rtl/uart_top.v`
- **Transmitter**: `rtl/uart_tx.v`
- **Receiver**: `rtl/uart_rx.v`
- **Baud Generator**: `rtl/baud_rate_generator.v`
- **Pin Assignments**: `constraints/rtl_uart.qsf`
- **Project Settings**: `quartus_project.qsf`
- **Testbench**: `sim/uart_tb.v`

## Additional Resources

- Review README.md for module descriptions
- Check Altera Cyclone II datasheet for pin specifications
- Review generated timing report for slack analysis
