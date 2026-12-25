# UART Controller with TX and RX FIFOs

A modular UART (Universal Asynchronous Receiver/Transmitter) controller implemented in synthesizable Verilog RTL. The design combines a baud rate generator, finite-state-machine-based transmitter and receiver, and independent transmit and receive FIFOs.

The project explores serial communication, synchronous digital design, clock-enable generation, asynchronous input synchronization, oversampling, circular buffers, and RTL verification. It provides a foundation for a reusable UART peripheral for FPGA and SoC designs.

> **Project status:** Basic RTL implementation and self-checking testbenches are available. Full simulation verification, synthesis, and hardware validation remain pending.

## Features

- Full-duplex asynchronous serial communication
- Default 50 MHz system clock and 9600 baud
- 8N1 frame format: 8 data bits, no parity, one stop bit
- LSB-first transmission
- Separate TX and RX clock-enable generation
- 16× receiver oversampling and mid-bit sampling
- Two-flip-flop synchronization of asynchronous RX input
- Independent, parameterized TX and RX FIFOs
- Full and empty flags, overflow/underflow prevention
- First-word fall-through FIFO output
- Receiver overrun detection
- Synchronous active-high reset
- Self-checking testbenches and VCD waveform generation

## 1. System Architecture

```mermaid
flowchart LR
    CLK["System clock"] --> BG["Baud rate generator"]
    BG -->|tx_enb| TX["TX FSM"]
    BG -->|rx_enb| RX["RX FSM"]
    DIN["Parallel data input"] --> TF["TX FIFO"]
    TF --> TX
    TX --> TXPIN["Serial TX"]
    RXPIN["Serial RX"] --> RX
    RX --> RF["RX FIFO"]
    RF --> DOUT["Parallel data output"]
```

The transmitter and receiver operate independently, enabling simultaneous transmission and reception. Internally, every sequential block uses the same system clock. The baud rate generator provides clock-enable pulses rather than creating separate derived clocks.

## 2. UART Fundamentals

UART transmits and receives serial data without a shared clock between the communicating devices. Both devices must agree on the baud rate and frame format.

### Current configuration

| Parameter | Value |
|---|---|
| System clock frequency | 50 MHz |
| Baud rate | 9600 bps |
| Start bits | 1 |
| Data bits | 8 |
| Parity | None |
| Stop bits | 1 |
| Bit order | Least significant bit first |
| Idle line level | Logic HIGH |
| RX oversampling | 16× |
| Default FIFO depth | 16 bytes per direction |
| Reset | Synchronous, active HIGH |

### UART frame format

```text
       Start         Data bits (LSB first)         Stop
Idle     bit      D0  D1  D2  D3  D4  D5  D6  D7    bit    Idle
  1       0       b0  b1  b2  b3  b4  b5  b6  b7     1       1
```

Ten serial bits are required to transmit one byte. At a nominal baud rate of 9600 bps:

- Bit period: 1 / 9600 = 104.167 µs
- Frame period: 10 / 9600 = 1.042 ms
- Maximum theoretical 8N1 payload rate: 960 bytes/s (excluding additional idle periods)

For example, transmitting hexadecimal `0xA5` (binary `10100101`) produces the following serial bit sequence:

```text
Start  D0 D1 D2 D3 D4 D5 D6 D7  Stop
  0     1  0  1  0  0  1  0  1    1
```

## 3. Repository Structure

```text
UART/
├── budrate_generator.v    # Baud rate and oversampling enables
├── transmitter.v          # UART transmitter FSM
├── reciver.v              # UART receiver FSM
├── uart_top.v             # Basic transmitter/receiver integration
├── fifo.v                 # Parameterized synchronous FIFO
├── uart_fifo_top.v        # FIFO-buffered UART integration
├── uart_tb.v              # Basic UART loopback testbench
├── fifo_tb.v              # Standalone FIFO testbench
├── uart_fifo_tb.v         # Integrated UART FIFO testbench
└── README.md
```

The source filenames and module names follow the current implementation, including the original spelling of `budrate_generator.v` and `reciver.v`.

## 4. RTL Module Description

### 4.1 Baud Rate Generator — `BudrateGenerator`

Generates one-system-clock-wide TX and RX enable pulses using independent counters.

```verilog
TX_DIV = (CLK_FREQ + BAUD_RATE/2) / BAUD_RATE;
RX_FREQ = BAUD_RATE * OVERSAMPLE;
RX_DIV = (CLK_FREQ + RX_FREQ/2) / RX_FREQ;
```

For the default configuration:

| Quantity | Value |
|---|---:|
| System clock period | 20 ns |
| TX divider | 5208 |
| RX divider | 326 |
| Actual TX bit period | 104.16 µs |
| Actual generated TX baud rate | 9600.61 bps |
| Nominal RX oversampling rate | 153600 Hz |
| Actual RX enable rate | 153374.23 Hz |

The divider calculation rounds to the nearest integer. As a result, generated rates are approximate; the actual RX sampling ratio relative to the generated TX baud rate is about 15.975 rather than exactly 16.

### 4.2 UART Transmitter — `Transmitter`

Converts an 8-bit parallel input into a serial UART frame using a four-state FSM.

```mermaid
stateDiagram-v2
    [*] --> IDLE
    IDLE --> START: wr_enb / latch byte
    START --> DATA: tx_enb / drive start bit
    DATA --> DATA: tx_enb / transmit next bit
    DATA --> STOP: eighth data bit sent
    STOP --> IDLE: stop period complete
```

| State | Operation |
|---|---|
| IDLE | TX remains HIGH; accept a byte when write enable is asserted. |
| START | Wait for the TX enable and drive a LOW start bit. |
| DATA | Send eight data bits, LSB first, on successive TX enables. |
| STOP | Drive a HIGH stop bit for a full baud period, then return to IDLE. |

`busy` indicates that the transmitter FSM is not in IDLE. A write request is accepted in IDLE only.

### 4.3 UART Receiver — `uart_reciver`

Converts incoming serial data into an 8-bit parallel word. The asynchronous RX input first passes through a two-flip-flop synchronizer. The receiver checks the start bit around its midpoint, samples each data bit near its center, and checks the stop bit before publishing the received byte.

```mermaid
stateDiagram-v2
    [*] --> START
    START --> START: detect and validate start bit
    START --> DATA: start bit period complete
    DATA --> DATA: sample next data bit
    DATA --> STOP: eight bits sampled
    STOP --> START: stop period complete
```

| State | Operation |
|---|---|
| START | Detect LOW RX; reject a false start if the signal is HIGH at the midpoint. |
| DATA | Sample RX near the midpoint of each bit and store it in the temporary register. |
| STOP | Check for a HIGH stop bit; publish valid data and assert ready. |

The receiver uses a four-bit sample counter (0–15) and a three-bit data index (0–7). It currently assumes 16× oversampling.

### 4.4 Synchronous FIFO — `fifo`

The reusable FIFO decouples the producer and consumer of parallel data. Both read and write operations use the same system clock.

| Parameter | Default |
|---|---:|
| DATA_WIDTH | 8 |
| DEPTH | 16 |
| Write/read pointer width | 4 bits (default depth) |
| Count register width | 5 bits (default depth) |

The memory is implemented as a register array, with read and write pointers and a count register.

```verilog
assign full  = (count == DEPTH);
assign empty = (count == 0);
assign read_valid  = rd_enb && !empty;
assign write_valid = wr_enb && (!full || read_valid);
```

- A successful write increments the write pointer.
- A successful read increments the read pointer.
- Both pointers wrap at DEPTH − 1, including non-power-of-two depths.
- A write to a full FIFO is rejected unless a simultaneous valid read frees a slot.
- A read from an empty FIFO is rejected.
- Simultaneous valid reads and writes leave the count unchanged.
- The head word is available combinationally whenever the FIFO is nonempty (first-word fall-through).
- A simultaneous read and write on an empty FIFO stores the new byte; it does not bypass the FIFO.

### 4.5 Basic UART Core — `uart_top`

Instantiates the baud rate generator, transmitter, and receiver. It exposes a direct TX write/busy handshake and an RX ready/clear handshake.

### 4.6 FIFO-Buffered UART — `uart_fifo_top`

Integrates two FIFO instances with the basic UART core. This reduces the need for the external producer or consumer to service individual serial frames immediately.

```verilog
assign tx_start = !tx_busy && !tx_empty;
assign rx_write = rx_rdy && (!rx_full || rd_enb);
assign rx_rdy_clr = rx_rdy;
```

The TX FIFO automatically supplies data when the transmitter becomes idle. On reception, each valid byte is stored in the RX FIFO when space is available. If no space is available and no simultaneous read occurs, the byte is discarded and the sticky overrun flag is asserted.

## 5. Top-Level Interface

Module: `uart_fifo_top`

### Parameters

| Parameter | Default | Description |
|---|---:|---|
| CLK_FREQ | 50_000_000 | System clock frequency in Hz |
| BAUD_RATE | 9600 | UART baud rate |
| FIFO_DEPTH | 16 | Capacity of each FIFO, in bytes |

RX oversampling is fixed at 16 in this wrapper.

### Ports

| Signal | Direction | Width | Description |
|---|---|---:|---|
| clk | Input | 1 | System clock |
| rst | Input | 1 | Synchronous active-high reset |
| wr_enb | Input | 1 | Request to enqueue a TX byte |
| data_in | Input | 8 | Parallel transmit data |
| tx | Output | 1 | Serial transmit line |
| tx_full | Output | 1 | TX FIFO full |
| tx_busy | Output | 1 | Transmitter FSM busy |
| rx | Input | 1 | Async serial receive line |
| rd_enb | Input | 1 | Request to dequeue an RX byte |
| data_out | Output | 8 | Current RX FIFO head word |
| rx_empty | Output | 1 | RX FIFO empty |
| rx_full | Output | 1 | RX FIFO full |
| rx_overrun | Output | 1 | Sticky RX overrun flag, cleared by reset |

**TX interface:** Assert `wr_enb` with stable `data_in` on a rising clock edge when `tx_full=0`. The wrapper does not accept a producer write while `tx_full=1`, even if a TX dequeue occurs on the same edge. Holding write enable high across multiple eligible clock edges enqueues multiple bytes.

**RX interface:** When `rx_empty=0`, sample `data_out` and assert `rd_enb` on a rising clock edge to consume that byte. The head advances after the clock edge. Do not interpret the output as valid when the FIFO is empty.

**Status:** `tx_busy` reports the state of the serial transmitter, not whether the entire TX FIFO has drained. `rx_overrun` remains asserted until reset.

## 6. Verification and Simulation

### Requirements

- Icarus Verilog (`iverilog` and `vvp`)
- GTKWave for optional waveform inspection

Run the following commands from the repository root with the corresponding source files present.

### A. Basic UART loopback

```bash
iverilog -g2012 -s uart_tb -o uart_sim \
    budrate_generator.v transmitter.v reciver.v uart_top.v uart_tb.v

vvp uart_sim
gtkwave uart.vcd
```

The testbench connects TX directly to RX and compares transmitted and received bytes using six test patterns: A5, 55, AA, FF, 00, and 42.

### B. Standalone FIFO verification

```bash
iverilog -g2012 -s fifo_tb -o fifo_sim fifo.v fifo_tb.v

vvp fifo_sim
gtkwave fifo.vcd
```

The testbench covers FIFO ordering, full and empty flags, blocked overflow/underflow, circular pointer wrapping, simultaneous read/write, and reset. It uses a non-power-of-two test depth of three.

### C. Integrated UART FIFO verification

```bash
iverilog -g2012 -s uart_fifo_tb -o uart_fifo_sim \
    budrate_generator.v transmitter.v reciver.v uart_top.v \
    fifo.v uart_fifo_top.v uart_fifo_tb.v

vvp uart_fifo_sim
gtkwave uart_fifo.vcd
```

The testbench is designed to verify:

| Test | Objective |
|---|---|
| Multiple-byte transmission | Check ordering and byte accuracy through both FIFOs. |
| RX FIFO empty | Confirm all stored words are consumed. |
| RX FIFO full | Verify the capacity flag. |
| Receiver overrun | Detect a byte arriving when no storage is available. |
| Data integrity | Check that the overrun does not overwrite unread words. |
| Reset | Clear the sticky overrun flag. |

**Verification status:** These are intended test cases and expected behavior, not measured or recorded simulation results. Run the testbenches locally and inspect the generated waveforms before marking the project as verified.

### Suggested waveform signals

- `clk`, `rst`, `tx_enb`, `rx_enb`
- `tx`, `rx`, `wr_enb`, `tx_busy`
- Transmitter and receiver state, bit index, and sample count
- FIFO read and write pointers, count, full and empty flags
- `data_in`, `data_out`, `rx_overrun`

## 7. Current Limitations

- Fixed 8N1 framing; parity and alternative data/stop-bit formats are not implemented.
- The RX FSM is hardcoded to 16× oversampling despite the baud generator's parameterized interface.
- Invalid stop bits are discarded, but there is no explicit framing-error output.
- RX sampling uses a single midpoint sample, not a majority-vote noise filter.
- Integer divider rounding introduces small clock-rate errors.
- Continuous back-to-back reception and baud-rate mismatch tolerance require independent verification; the receiver is not yet qualified for all timing conditions.
- The baud generator's counter-width expressions need guarding for divider values of one.
- No bus interface, programmable registers, interrupts, flow control, or hardware validation yet.

## 8. Future Development Roadmap

- [ ] Complete simulation and independent serial RX stimulus tests
- [ ] Verify continuous back-to-back frames, false starts, invalid stop bits, and baud mismatch
- [ ] Improve receiver timing and parameter handling
- [ ] Add configurable parity and stop bits
- [ ] Expose framing, parity, and overrun error flags
- [ ] Add programmable baud rate and control/status registers
- [ ] Implement interrupt generation and FIFO thresholds
- [ ] Integrate an AMBA APB interface
- [ ] Run synthesis and timing analysis
- [ ] Deploy and validate on FPGA hardware

## 9. Engineering Concepts Demonstrated

- Finite state machine design
- Sequential and combinational RTL
- Baud rate generation using counters
- Clock domain considerations and input synchronization
- Serial-to-parallel and parallel-to-serial conversion
- Circular buffers and FIFO flow control
- Parameterized module design
- Hierarchical RTL integration
- Directed testbench development and waveform debugging

## Author

**Roshan Bhatt**  
Electronics, Communication and Information Engineering  
IOE, Thapathali Campus, Nepal

Developed as a practical digital design and Verilog RTL learning project.
