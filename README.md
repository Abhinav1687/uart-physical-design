# UART Physical Design | SKY130HD | Verilog | OpenROAD

## 1. Project overview

This project covers RTL verification and physical design of an AXI-stream
UART transmitter and receiver using the SKY130HD platform.

The UART RTL is based on the design supplied with OpenROAD-flow-scripts
(ORFS). Original source files and copyright notices are preserved.

The project studies the conversion of RTL into a physical chip layout,
including synthesis, floorplanning, placement, clock tree synthesis and routing.

## 2. RTL modules

- `rtl/uart.v` — Top-level UART module.
- `rtl/uart_tx.v` — UART transmitter.
- `rtl/uart_rx.v` — UART receiver.

The default data width is 8 bits. The design includes AXI-stream interfaces,
UART TX/RX pins, programmable prescale and status signals.

## 3. Tools and platform

- OS: Windows 11 with WSL2 Ubuntu
- Crucible: 1.0.0
- Icarus Verilog: 14.0.0
- Yosys: 0.63.0
- OpenROAD: 26Q3-771-g7cfb2105c9
- OpenSTA: 3.1.0.0
- KLayout: 0.30.0
- PDK: SKY130HD

## 4. RTL verification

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

- Regression log: `logs/uart_regression.log`
- Simulation waveform: `results/uart_tb.vcd`

### Run the RTL regression

From the project root:

    mkdir -p results logs

    iverilog -g2012 -Wall -s uart_tb \
      -o results/uart_tb.vvp \
      rtl/uart.v rtl/uart_tx.v rtl/uart_rx.v tb/uart_tb.v

    vvp results/uart_tb.vvp | tee logs/uart_regression.log

## 5. Initial physical-design run

The initial baseline run used:

- Platform: SKY130HD
- Core utilization target: 30%
- Clock period: 100 ns
- Input delay: 20% of clock period
- Output delay: 20% of clock period

### Baseline results

| Metric | Result |
|---|---:|
| Reported design area | 5,401 um^2 |
| Reported utilization | 37% |
| Detailed-route wire length | 11,237 um |
| Detailed-route vias | 3,980 |
| Final detailed-route iteration | 0 reported violations |

The final GDS was generated and opened in KLayout.

### Physical verification limitations

The local ORFS compatibility patch contains changes required by the
installed OpenROAD build. Some checks are skipped because the
corresponding commands or options are unsupported or fail in this build:

- The standalone antenna-check invocation is disabled because it
  triggers ANT-0008.
- Congestion reporting is disabled.
- A PDN-stage placement check is disabled.

Therefore, the zero-violation result reported by the final detailed-route
iteration must not be interpreted as complete DRC, antenna or physical
signoff. These skipped checks require independent verification using
a supported tool flow.

The final OpenROAD reporting process also exited with a Qt library
compatibility error (GUI-0077), after the final database, DEF, SDC,
SPEF and Verilog files had been written. The Makefile therefore did
not exit successfully. Relevant logs and generated outputs have been retained.

## 6. Physical-design configuration

- `flow/config.mk` — ORFS design configuration.
- `flow/uart.sdc` — Timing constraints.

`SETUP_REPAIR_PHASES` is left unset. ORFS therefore uses its default
timing-repair phases; no custom phase selection is imposed.

## 7. ORFS compatibility patch

The installed ORFS checkout required compatibility adjustments for the
OpenROAD build used in this project.

The patch is stored at:

`patches/orfs-openroad-compat.patch`

It modifies eight ORFS scripts:

- `cts.tcl`
- `detail_place.tcl`
- `global_place.tcl`
- `global_route.tcl`
- `pdn.tcl`
- `resize.tcl`
- `util.tcl`
- `write_binary_libs.tcl`

The changes include adjustments to parasitic-estimation modes,
placement-check options, detailed-placement arguments and Liberty
output handling. The patch also disables certain checks that are
incompatible with this OpenROAD build. See the physical verification
limitations above.

### ORFS base version

The patch was generated against this ORFS commit:

`122fe36e0a435d654791eea9ac736360b24ab3b3`

It was tested by applying it to a clean worktree at that commit.

### Reproduce the ORFS setup from a clean checkout

Set the project and ORFS paths:

    export PROJECT_ROOT="$HOME/projects/WSS-I1-UART"
    export ORFS_ROOT="$HOME/projects/OpenROAD-flow-scripts"

Clone the required ORFS version and apply the compatibility patch:

    git clone https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts.git "$ORFS_ROOT"

    cd "$ORFS_ROOT"
    git checkout 122fe36e0a435d654791eea9ac736360b24ab3b3

    git apply --check "$PROJECT_ROOT/patches/orfs-openroad-compat.patch"
    git apply "$PROJECT_ROOT/patches/orfs-openroad-compat.patch"

Run the physical-design flow:

    cd "$ORFS_ROOT/flow"

    make DESIGN_CONFIG="$PROJECT_ROOT/flow/config.mk" \
      SWAP_ARITH_OPERATORS=0

Generate GDS:

    make DESIGN_CONFIG="$PROJECT_ROOT/flow/config.mk" \
      SWAP_ARITH_OPERATORS=0 \
      KLAYOUT_CMD=/usr/bin/klayout \
      gds

Do not apply the patch a second time to an ORFS checkout that
already has these modifications.

## 8. Generated outputs

Important physical-design outputs include:

- `6_final.def` — Final routed design in DEF format.
- `6_final.gds` — Final layout for viewing in KLayout.
- `6_final.odb` — Final OpenROAD database.
- `6_final.sdc` — Final timing constraints.
- `6_final.spef` — Extracted parasitics.
- `6_final.v` — Final routed Verilog netlist.

The project also retains simulation logs, physical-design logs,
reports and screenshots.

## 9. Repository structure

- `rtl/` — UART RTL source files.
- `tb/` — Self-checking regression testbench.
- `flow/` — Physical-design configuration and SDC.
- `logs/` — Simulation and physical-design logs.
- `results/` — Simulation waveform and physical-design outputs.
- `screenshots/` — KLayout and GTKWave screenshots.
- `patches/` — ORFS compatibility patch.
- `LICENSE` — Project license.
- `THIRD_PARTY.md` — Third-party source attribution.
- `AI_USE.md` — AI-use disclosure.

## 10. Week 2 timing and utilisation sweep

The Week 2 sweep covers four clock periods (100, 10, 4 and 3 ns) at 30%, 45% and 60% target utilisation. The held-out run is 2.5 ns / 50%. Supplemental boundary tests at 2.5 ns / 45% and 2 ns / 45% are recorded separately.

### Running the sweep

Run the main sweep after configuring the ORFS and Crucible environment:

```bash
./scripts/run_sweep.sh
python3 scripts/collect_results.py
```

Run the held-out test separately:

```bash
RUN_ID=heldout_p2p5_u50 ./scripts/run_heldout.sh
python3 scripts/collect_results.py
```

### Results

The main sweep completed all 12 parameter combinations. All 12 produced final layouts with positive setup and hold slack and zero detailed-route violations.

The held-out 2.5 ns / 50% run passed with setup WNS of +0.10 ns and hold WNS of +0.48 ns.

The supplemental 2.5 ns / 45% run also passed, with setup WNS of +0.14 ns.

The supplemental 2 ns / 45% run failed setup timing during global routing, with WNS of -0.30 ns. It did not produce a final layout.

The results collector generates:

- `results/sweep/summary.csv` — machine-readable results.
- `results/sweep/summary.md` — formatted results table.
- `results/sweep/critical_paths.md` — critical path startpoints and endpoints.

### Reproducibility and limitations

The flow uses the compatibility patch in `patches/orfs-openroad-compat.patch`. Apply it to the documented ORFS version before running the sweep. See the earlier sections of this README for environment setup and physical-verification limitations.

Some completed runs return a nonzero Make exit code because of a Qt GUI-0077 error after the final outputs have been written. Check for the final ODB and GDS files, and the separate GDS-generation result, rather than treating that GUI error alone as a design failure.

