export WSS_ROOT = $(abspath $(dir $(DESIGN_CONFIG))/..)

export DESIGN_NAME = uart
export DESIGN_NICKNAME = uart
export PLATFORM = sky130hd

export VERILOG_FILES = \
    $(WSS_ROOT)/rtl/uart.v \
    $(WSS_ROOT)/rtl/uart_tx.v \
    $(WSS_ROOT)/rtl/uart_rx.v

export SDC_FILE = $(WSS_ROOT)/flow/uart.sdc

export CORE_UTILIZATION = 30
export TNS_END_PERCENT = 100

export SETUP_REPAIR_PHASES =
export SWAP_ARITH_OPERATORS = 0
