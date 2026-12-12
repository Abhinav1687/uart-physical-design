# UART Physical Design | SKY130HD | Verilog | OpenROAD

## Project overview

This project covers RTL verification and initial physical design of an
AXI-stream UART transmitter and receiver using the SKY130HD platform.

The design uses the UART RTL supplied with OpenROAD-flow-scripts.
The original source files and copyright notices are preserved.

## RTL modules

- `uart.v` — Top-level UART module.
- `uart_tx.v` — UART transmitter.
- `uart_rx.v` — UART receiver.

The default data width is 8 bits. The design includes AXI-stream
interfaces, UART TX/RX pins, programmable prescale, and status signals.

## Tools and platform

- OS: Windows 11 with WSL2 Ubuntu
- Crucible: 1.0.0
- Icarus Verilog: 14.0.0
- Yosys: 0.63.0
- OpenROAD: 26Q3-771-g7cfb2105c9
- OpenSTA: 3.1.0.0
- KLayout: 0.30.0
- PDK: SKY130HD

## RTL verification

The self-checking testbench is `tb/uart_tb.v`.

| Test | Description | Result |
|---|---|---|
| F1 | Reset behaviour | PASS |
| F2 | UART transmit waveform | PASS |
| F3 | UART receive byte | PASS |
| F4 | 256-byte random loopback | PASS |
| F5 | Framing error detection | PASS |
| F6 | Overrun error detection | PASS |

F4 completed with 256 received bytes and zero data mismatches.

Regression log: `logs/uart_regression.log`  
Simulation waveform: `results/uart_tb.vcd`

## Physical design

The initial physical-design run used:

- Platform: SKY130HD
- Core utilization target: 30%
- Clock period: 100 ns
- Input/output delay: 20% of the clock period

| Metric | Result |
|---|---:|
| Reported design area | 5,401 um^2 |
| Reported utilization | 37% |
| Detailed-route wire length | 11,237 um |
| Detailed-route vias | 3,980 |
| Final detailed-route iteration | 0 reported violations |
| Antenna checks | 0 net and 0 pin violations |

The final GDS was generated and opened in KLayout.

The final OpenROAD reporting process exited with a Qt library
compatibility error (GUI-0077), after the final database, DEF, SDC,
SPEF and Verilog files had been written. The Makefile therefore
did not exit successfully. This limitation is retained in the logs.

## Reproducing RTL simulation

From the project root, run:

`iverilog -g2012 -Wall -s uart_tb -o results/uart_tb.vvp rtl/uart.v rtl/uart_tx.v rtl/uart_rx.v tb/uart_tb.v`

Then run:

`vvp results/uart_tb.vvp`

## Physical-design configuration

The ORFS configuration is `flow/config.mk` and the timing constraints
are in `flow/uart.sdc`.

The physical-design run used local compatibility adjustments to
the ORFS scripts for the installed OpenROAD build.

## Repository structure

- `rtl/` — UART RTL source files
- `tb/` — Self-checking regression testbench
- `flow/` — Physical-design configuration and SDC
- `logs/` — Simulation and physical-design logs
- `results/` — Simulation waveform and physical-design outputs
- `report/` — Project reports
- `screenshots/` — KLayout and GTKWave screenshots
