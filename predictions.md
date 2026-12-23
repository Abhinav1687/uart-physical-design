# Week 2 — Pre-sweep Predictions

Date: 23 December 2026
Platform: SKY130HD
Design: UART

These predictions were prepared before executing the Week 2 experiment
matrix. The baseline reference is the 100 ns, 30% utilisation run.

## Experiment matrix

Clock periods: 100 ns, 10 ns, 4 ns, 3 ns.
Target core utilisations: 30%, 45%, 60%.

A total of 12 main runs will be performed.

## P1 — Minimum passing clock period

Prediction: 4 ns at 45% target core utilisation will be the smallest
period in the main matrix that passes setup timing.

Reasoning: The baseline final report gives a minimum core-clock
period of 3.25 ns. A 4 ns target is expected to pass, while 3 ns
is expected to fail.

## P2 — Area trends

Prediction: Tightening the clock period will cause a modest increase
in final standard-cell area because timing optimisation can require
cell resizing and additional buffers.

Changing target core utilisation is expected to affect core/die area
more strongly than synthesized cell area. Some variation in cell area
may still occur due to placement, buffering and timing repair.

## P3 — Critical design half

Prediction: uart_tx will contain the worst setup path at the tightest
period.

Evidence: The baseline final timing report identifies a maximum-delay
path from input prescale[0] to uart_tx_inst.prescale_reg[13].
The path passes through input buffering and combinational logic,
including half-adder and logic-gate stages.

## P4 — Hold-fixing cell insertion

Prediction: No dedicated hold-fixing cells will be required at the
tightest period.

Evidence: The baseline physical-design log reports "No hold violations
found" at both timing-repair stages. The reported total of 46 timing
repair buffers cannot be attributed specifically to hold repair.

This prediction may be affected by placement and clock-tree changes
at higher utilisation.

## Measurement and interpretation

All predictions will be evaluated against the recorded results.
Failed runs will be retained with their failure reason. Predictions
will not be silently changed after observing the sweep results.
