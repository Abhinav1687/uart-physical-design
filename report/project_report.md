# UART Physical Design — Project Report
## Project I-1: Physical Design of a UART | Week 2

**Date:** 23 December 2026  
**Top module:** `uart` | **PDK:** SKY130HD

## 1. Objective and RTL verification

I used the UART transmitter and receiver RTL with a self-checking testbench and the SKY130HD physical-design flow. All six RTL regression tests passed: reset behaviour (F1), transmit waveform (F2), receive byte (F3), 256-byte random loopback with zero mismatches (F4), framing-error detection (F5), and overrun-error detection (F6).

The regression log is `logs/uart_regression.log`; the waveform is `results/uart_tb.vcd`.

## 2. Experimental setup

I ran 12 configurations using clock periods of 100, 10, 4 and 3 ns, at target core utilisations of 30%, 45% and 60%. Input and output delays were kept at 20% of the clock period.

Synthesis produced 529 instances with an area of 4,561.88 µm² in every main run. I also completed the held-out run at 2.5 ns / 50%, and supplemental boundary checks at 2.5 ns / 45% and 2 ns / 45%.

## 3. Main sweep results

Each cell shows **final area (µm²) / setup WNS (ns)**.

| Period | 30% target | 45% target | 60% target |
|---:|---:|---:|---:|
| 100 ns | 5,401 / 77.44 | 5,298 / 77.52 | 5,220 / 77.53 |
| 10 ns | 5,401 / 5.45 | 5,259 / 5.52 | 5,234 / 5.51 |
| 4 ns | 5,469 / 0.66 | 5,314 / 0.76 | 5,286 / 0.64 |
| 3 ns | 5,604 / 0.11 | 5,436 / 0.24 | 5,398 / 0.15 |

All 12 main runs generated final layouts. Each had positive final setup and hold slack, and the detailed router's final iteration reported zero violations. Hold slack ranged from +0.46 to +0.48 ns. Estimated power ranged from 0.137 to 4.94 mW; these are tool estimates, not measured silicon power.

## 4. Held-out and boundary results

| Run | Setup WNS | Hold slack | Final area | Power | Wirelength | DRC |
|---|---:|---:|---:|---:|---:|---:|
| Held-out 2.5 ns / 50% | +0.10 ns | +0.48 ns | 5,644 µm² | 5.73 mW | 11,301 µm | 0 |
| Supplemental 2.5 ns / 45% | +0.14 ns | +0.47 ns | 5,758 µm² | 5.97 mW | 11,664 µm | 0 |
| Supplemental 2 ns / 45% | −0.30 ns* | +0.52 ns* | — | — | — | — |

*The 2 ns values are from the global-route report. This run had setup TNS of −11.89 ns and did not produce a final `6_finish.rpt`; final area, detailed-route DRC and power are therefore unavailable.*

At 45% utilisation, 2.5 ns is the lowest tested period that passed, while 2 ns failed. The exact boundary lies between these two tested points. At 30% and 60%, 3 ns is the lowest period tested with a completed passing final layout.

## 5. Predictions and trends

- **P1 — minimum passing period:** My prediction of 4 ns at 45% was too conservative. The 2.5 ns / 45% run passed and the 2 ns / 45% run failed. I did not determine the exact minimum period.
- **P2 — area and utilisation:** Supported. Synthesis area stayed constant at 4,561.88 µm². Final area increased from 100 to 3 ns at each utilisation: 5,401 to 5,604 µm² (30%), 5,298 to 5,436 µm² (45%), and 5,220 to 5,398 µm² (60%).
- **P3 — critical path module:** Partly supported. At 3 ns, the worst endpoint was in `uart_tx` at 30%, but in `uart_rx` at 45% and 60%. The held-out path ended in `uart_rx`; the supplemental 2.5 ns / 45% path ended in `uart_tx`. The 2 ns failing path was internal to `uart_rx`.
- **P4 — hold repair:** Supported for the tested runs. Hold slack remained positive and the CTS/global-route logs reported no hold violations. One buffer was inserted during held-out global-route timing repair, but the same log reported no hold violations, so I do not attribute that buffer to hold fixing.

The results show three trends: setup margin falls sharply as the clock period tightens; synthesis area remains constant while physical optimisation changes final area; and estimated power rises substantially at shorter periods. Full per-run metrics and critical paths are retained in `results/sweep/summary.csv` and `results/sweep/critical_paths.md`.

## 6. Reproducibility and limitations

The main sweep is run by `scripts/run_sweep.sh`; the held-out run is run by `scripts/run_heldout.sh`. `python3 scripts/collect_results.py` regenerates the CSV and Markdown result tables from saved reports.

The ORFS compatibility patch is `patches/orfs-openroad-compat.patch`, generated against ORFS commit `122fe36e0a435d654791eea9ac736360b24ab3b3`. It adjusts unsupported OpenROAD command options and disables selected incompatible checks, including standalone antenna invocation and congestion reporting. Therefore, zero detailed-route violations must not be interpreted as complete DRC, antenna or physical signoff.

The final reporting step can also terminate with Qt error `GUI-0077` after reports and final outputs have been written. GDS generation returned successfully for the completed layout runs.

## 7. KLayout screenshot

![Week 2 routed UART layout at 2.5 ns and 45% target utilisation](../screenshots/uart_layout_week2.png)
