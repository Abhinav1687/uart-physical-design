# Winter Semiconductor School — Week 1 Report
## Project I-1: Physical Design of a UART

**Date:** 12 December 2026  
**Top module:** uart  
**PDK:** SKY130HD

## 1. Objective

The objective was to set up the semiconductor design environment,
verify the UART RTL using the F1-F6 regression tests, create an
ORFS configuration and SDC, and complete an initial physical-design run.

## 2. Tool setup

The environment was set up in WSL2 Ubuntu using Crucible.
Icarus Verilog, Yosys, OpenROAD, OpenSTA, GTKWave and KLayout
were installed and checked.

## 3. RTL verification

A self-checking Verilog testbench was created and all six tests passed:

- F1: Reset behaviour — PASS
- F2: Transmit waveform — PASS
- F3: Receive byte — PASS
- F4: 256-byte random loopback — PASS, zero mismatches
- F5: Framing error detection — PASS
- F6: Overrun error detection — PASS

The regression output is saved in `logs/uart_regression.log`.

## 4. Physical-design configuration

A SKY130HD configuration was created with the UART top module,
three RTL source files, 30% target core utilization and a 100 ns
initial clock period. Input and output delays were set to 20%
of the clock period.

The configuration and constraints are saved under `flow/`.

## 5. Physical-design results

The design completed synthesis, floorplanning, placement,
clock-tree synthesis and detailed routing.

Reported results:

- Design area: 5,401 um^2
- Reported utilization: 37%
- Detailed-route wire length: 11,237 um
- Detailed-route vias: 3,980
- Final detailed-route iteration: zero reported violations
- Antenna checks: zero net and zero pin violations

The final GDS was generated and opened successfully in KLayout.

The final reporting process encountered a Qt library compatibility
error (GUI-0077) after the final database and output files had been
written. The Makefile run therefore exited with an error.

## 6. Deliverables

- UART RTL source files
- F1-F6 testbench and regression log
- GTKWave simulation waveform
- SKY130HD ORFS configuration and SDC
- Final DEF, ODB, GDS, SPEF and synthesized Verilog
- Physical-design reports and logs

## 7. Conclusion

The UART passed all six RTL regression tests, including the
256-byte loopback test. An initial SKY130HD physical-design run
produced a routed layout and a GDS that was opened in KLayout.
