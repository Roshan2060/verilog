# Verilog HDL — Digital Design and RTL Engineering

![Language](https://img.shields.io/badge/Language-Verilog-blue)
![Domain](https://img.shields.io/badge/Domain-Digital%20Design-purple)
![Focus](https://img.shields.io/badge/Focus-RTL%20%26%20FPGA-teal)
![Status](https://img.shields.io/badge/Status-In%20Development-orange)

## Overview

A collection of Verilog RTL designs, testbenches, and digital hardware projects exploring digital logic, communication protocols, computer architecture, and FPGA-based systems.

This repository documents my learning journey in hardware description languages, RTL engineering, and digital IC design, with an emphasis on modular, parameterized, and synthesizable hardware development.

## Projects

| Project | Description | Status |
|---------|-------------|--------|
| [UART Controller](./UART/) | UART implementation with baud rate generation, TX/RX FSMs, 16× oversampling, TX/RX FIFOs, and overrun detection | RTL implemented; verification pending |

Each project contains its source code, testbenches, architectural documentation, and simulation instructions.

## Repository Structure

```text
verilog/
├── UART/
│   ├── budrate_generator.v
│   ├── transmitter.v
│   ├── reciver.v
│   ├── uart_top.v
│   ├── fifo.v
│   ├── uart_fifo_top.v
│   ├── uart_tb.v
│   ├── fifo_tb.v
│   ├── uart_fifo_tb.v
│   └── README.md
└── README.md
```

## Areas of Interest

- Digital logic design
- Combinational and sequential circuits
- Finite State Machine (FSM) design
- Register Transfer Level (RTL) design
- Digital communication protocols
- Computer architecture
- Arithmetic and datapath design
- Memory architectures and FIFOs
- FPGA-based hardware development
- RTL verification and simulation
- ASIC and digital IC design

## Tools and Technologies

| Category | Tools |
|----------|-------|
| Hardware Description Language | Verilog HDL |
| RTL Simulation | Icarus Verilog |
| Waveform Analysis | GTKWave |
| Development Environment | Visual Studio Code |
| Version Control | Git and GitHub |

## Getting Started

### Clone the Repository

```bash
git clone https://github.com/Roshan2060/verilog.git

cd verilog
```

Navigate to the desired project directory and follow its documentation for compilation, simulation, and verification.

### Example: UART Simulation

```bash
cd UART

iverilog -g2012 -s uart_tb -o uart_sim \
budrate_generator.v \
transmitter.v \
reciver.v \
uart_top.v \
uart_tb.v

vvp uart_sim

gtkwave uart.vcd
```

## Design Methodology

Each project follows a structured digital hardware development approach:

1. Understand the system architecture and requirements.
2. Design the individual hardware modules.
3. Implement synthesizable Verilog RTL.
4. Develop testbenches for functional verification.
5. Perform simulation and waveform analysis.
6. Optimize the design where necessary.
7. Perform synthesis and FPGA validation where applicable.
8. Document the architecture, implementation, and results.

## Development Roadmap

### Communication Protocols

- [x] UART RTL implementation
- [ ] Complete UART verification
- [ ] SPI Controller
- [ ] I2C Controller
- [ ] AMBA APB Interface
- [ ] AMBA AXI Interface

### Digital Hardware Design

- [ ] Arithmetic Logic Unit (ALU)
- [ ] Register File
- [ ] Synchronous and Asynchronous FIFOs
- [ ] Memory Controller
- [ ] Interrupt Controller
- [ ] Digital Signal Processing Modules

### Computer Architecture

- [ ] Basic Processor Design
- [ ] RISC-V Processor
- [ ] Pipelined Processor Architecture

### Verification and Implementation

- [ ] Advanced RTL Verification
- [ ] SystemVerilog Testbenches
- [ ] Logic Synthesis
- [ ] Static Timing Analysis
- [ ] FPGA Implementation

## Objectives

- Build a strong foundation in digital hardware engineering.
- Develop reusable and modular RTL components.
- Understand hardware architecture and timing constraints.
- Improve functional verification and debugging skills.
- Gain practical experience in FPGA and digital IC design.
- Build a comprehensive portfolio of hardware engineering projects.

## Author

**Roshan Bhatt**

Electronics, Communication and Information Engineering  
Institute of Engineering, Thapathali Campus  
Nepal

Interested in Digital IC Design, RTL Engineering, FPGA Development,
Embedded Systems, and Computer Architecture.

[GitHub Profile](https://github.com/Roshan2060)

---

*An ongoing journey from digital logic fundamentals to complex hardware architectures.*
