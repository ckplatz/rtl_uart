# UART Pinout and Connections

## FPGA Pin Assignments

The UART is configured with the following pins on the Cyclone II EP2C5F256C8:

```
Pin Name     Pin #    Function              Direction    Voltage
────────────────────────────────────────────────────────────────
clk_50m      J16      System Clock (50MHz)  Input        3.3V LVCMOS
rx           H13      UART Receiver         Input        3.3V LVCMOS
tx           F15      UART Transmitter      Output       3.3V LVCMOS
reset_n      E16      Reset (Active Low)    Input        3.3V LVCMOS
```

## Block Diagram

```
    ┌─────────────────────────────────────────────────────────┐
    │                    FPGA (Cyclone II)                    │
    │                  EP2C5F256C8 (FBGA256)                  │
    │                                                          │
    │  ┌────────────────────────────────────────────────────┐ │
    │  │              UART Top Module                       │ │
    │  │                                                     │ │
    │  │  ┌──────────────────────────────────────────────┐ │ │
    │  │  │  Baud Rate Generator (50MHz → 153.6kHz)    │ │ │
    │  │  │  Divisor = 325                             │ │ │
    │  │  └──────────────────────────────────────────────┘ │ │
    │  │                                                     │ │
    │  │  ┌──────────────────────────────────────────────┐ │ │
    │  │  │  UART Transmitter (TX)                      │ │ │
    │  │  │  - 8 data bits                              │ │ │
    │  │  │  - 1 stop bit                               │ │ │
    │  │  │  - FSM-based control                        │ │ │
    │  │  └──────────────────────────────────────────────┘ │ │
    │  │           ↓                                         │ │
    │  │         pin F15 (TX Output, idle-high)             │ │
    │  │                                                     │ │
    │  │  ┌──────────────────────────────────────────────┐ │ │
    │  │  │  UART Receiver (RX)                         │ │ │
    │  │  │  - 8 data bits                              │ │ │
    │  │  │  - 1 stop bit                               │ │ │
    │  │  │  - 16x sampling per bit                     │ │ │
    │  │  └──────────────────────────────────────────────┘ │ │
    │  │           ↑                                         │ │
    │  │         pin H13 (RX Input)                         │ │
    │  │                                                     │ │
    │  └────────────────────────────────────────────────────┘ │
    │                       ↑                                  │
    │                    pin J16                              │
    │                    (50MHz Clock)                        │
    └─────────────────────────────────────────────────────────┘
```

## Connection Examples

### Direct UART to UART (3.3V Level)
```
Cyclone II FPGA          External Device
─────────────────────────────────────────
    F15 (TX) ─────────────────> RX
    H13 (RX) <───────────────── TX
    GND ─────────────────> GND
```

### RS-232 Level Shifter (MAX232/RS232 Converter)
```
Cyclone II FPGA      MAX232/ST232       DB-9 Serial Port
──────────────────────────────────────────────────────────
F15 (TX) ──────────> RX_in ──────────> TX (pin 3)
H13 (RX) <────────── TX_out ────────── RX (pin 2)
GND ────────────────> GND ──────────> GND (pin 5)
                                       
Capacitors: 1µF ceramic across power pins (for MAX232)
```

### Loopback Test Configuration
```
Cyclone II FPGA
─────────────────
F15 (TX) ──────┐
               ├──> H13 (RX)
```

## Pin Location on FBGA Package

The Cyclone II EP2C5F256C8 uses a 256-pin BGA package.

Pin locations (approximate):
```
     A    B    C    D    E    F    G    H    J    K  ...
 1   ·    ·    ·    ·    ·    ·    ·    ·    ·    ·
 2   ·    ·    ·    ·    ·    ·    ·    ·    ·    ·
 ...
13   ·    ·    ·    ·    ·    ·    ·   H13   ·    ·
 ...
15   ·    ·    ·    ·    ·   F15   ·    ·    ·    ·
 ...
16   ·    ·    ·    ·   E16   ·    ·    ·   J16   ·
```

## Electrical Specifications

### Input Pins (RX, Clock, Reset)
- **Voltage**: 3.3V LVCMOS
- **Input High (Vih)**: 2.0V minimum
- **Input Low (Vil)**: 0.8V maximum
- **Input Current**: ±10mA max
- **Termination**: None required (LVCMOS)

### Output Pin (TX)
- **Voltage**: 3.3V LVCMOS
- **Output High (Voh)**: 2.4V minimum (at 8mA load)
- **Output Low (Vol)**: 0.4V maximum (at 8mA load)
- **Output Current**: ±24mA max per pin
- **Rise/Fall Time**: ~5-10ns (typical)

### Clock Input (J16)
- **Frequency**: 50 MHz ±0.1% recommended
- **Duty Cycle**: 50% ±5% recommended
- **Jitter**: <100ps RMS recommended for optimal performance

## Power Supply
- **Core Voltage (VCCINT)**: 1.2V (internal)
- **IO Voltage (VCCIO)**: 3.3V (for pins J16, H13, F15, E16)
- **Ground**: Multiple GND pins on FBGA package
- **Bulk Capacitors**: 10µF × 2 (3.3V and 1.2V)
- **Decoupling Capacitors**: 0.1µF × 8-10 near power pins

## UART Protocol Signals

### TX (F15) - Transmit Line
```
Idle State: 1 (HIGH)

Frame Format:
┌─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬─────┬──────┐
│Start│ Bit │ Bit │ Bit │ Bit │ Bit │ Bit │ Bit │ Bit │ Stop │
│ Bit │  0  │  1  │  2  │  3  │  4  │  5  │  6  │  7  │ Bit  │
│  0  │     │     │     │     │     │     │     │     │  1   │
├─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼─────┼──────┤
│ 1   │ 104 │ 104 │ 104 │ 104 │ 104 │ 104 │ 104 │ 104 │ 104  │
│ bit │µs   │µs   │µs   │µs   │µs   │µs   │µs   │µs   │ µs   │
└─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┴─────┴──────┘
  
Total frame time: 10 bits × 104.17µs = 1.04ms (approximately)
```

### RX (H13) - Receive Line
Same format as above.

## Timing Specifications

| Parameter | Value | Notes |
|-----------|-------|-------|
| Baud Rate | 9600 bps | Standard rate |
| Bits per second | 9600 | 1 start + 8 data + 1 stop |
| Bit Period | 104.17 µs | 1/9600 |
| Frame Time | 1.041 ms | 10 bits at 9600 bps |
| Samples per bit | 16 | For RX oversampling |
| Sample Rate | 153.6 kHz | 9600 × 16 |
| Max Clock Jitter (recommended) | <100 ps RMS | For reliable operation |

## Testing and Debug

### Loopback Test (Simplest)
1. Connect F15 to H13 (single wire jumper)
2. Apply reset
3. Any data transmitted should be received
4. Verify in simulation or with oscilloscope

### Oscilloscope Measurements
- **TX Signal** (F15): Should see 0V (start) and 3.3V (idle/data)
- **RX Signal** (H13): Should mirror TX if looped back
- **Clock** (J16): 50MHz square wave
- **Rise/Fall Time**: Should be <20ns

### Logic Analyzer
- Capture TX line during transmission
- Verify bit timing: 10.4µs per bit period
- Check start bit goes low, stop bit stays high

## Design Constraints and Considerations

1. **Clock Quality**: 50MHz clock must be clean with minimal jitter
2. **Ground Connection**: All GND pins must be properly connected
3. **Decoupling**: Place bypass capacitors close to pins
4. **Level Shifting**: If interfacing with 5V devices, use level shifter
5. **Cable Length**: Keep traces short to minimize reflections
6. **Termination**: Not needed for LVCMOS (open collector recommended)

## Reference Documentation
- Altera Cyclone II Device Datasheet (EP2C5Q100C8)
- UART Protocol Specification
- RS-232/RS-422 Interface Standards
