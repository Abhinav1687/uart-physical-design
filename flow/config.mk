export PROJECT_ROOT = $(abspath $(dir $(DESIGN_CONFIG))/..)

export DESIGN_NAME = uart
export DESIGN_NICKNAME = uart
export PLATFORM = sky130hd

export VERILOG_FILES = \
    $(PROJECT_ROOT)/rtl/uart.v \
    $(PROJECT_ROOT)/rtl/uart_tx.v \
    $(PROJECT_ROOT)/rtl/uart_rx.v

export SDC_FILE = $(PROJECT_ROOT)/flow/uart.sdc

export CORE_UTILIZATION = 30
export TNS_END_PERCENT = 100

export SETUP_REPAIR_PHASES =
export SWAP_ARITH_OPERATORS = 0
