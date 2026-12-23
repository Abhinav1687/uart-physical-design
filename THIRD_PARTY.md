# Third-Party Components and Attributions

## UART RTL from OpenROAD-flow-scripts

The following UART RTL source files are based on the UART design distributed
with OpenROAD-flow-scripts (ORFS):

- rtl/uart.v
- rtl/uart_tx.v
- rtl/uart_rx.v

The original source files contain MIT License copyright and permission
notices. These notices have been retained in the source files.

Source project:
https://github.com/The-OpenROAD-Project/OpenROAD-flow-scripts

The UART RTL is used as the fixed design under test for the Winter
Semiconductor School I-1 Physical Design of a UART project.

## ORFS compatibility modifications

Compatibility modifications to ORFS flow scripts are documented in:

patches/orfs-openroad-compat.patch

These modifications are intended to accommodate the OpenROAD build used
in this project. They are separate from the UART RTL.
