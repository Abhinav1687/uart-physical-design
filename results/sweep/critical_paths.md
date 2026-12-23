# UART Critical Paths

| Run | Timing stage | Startpoint | Endpoint | Result |
|---|---|---|---|---|
| p100_u30 | 6_finish | prescale[0] (input port clocked by vclk_core_clock) | uart_tx_inst.prescale_reg[13]$_SDFFE_PP0P_ | PASS |
| p100_u45 | 6_finish | prescale[0] (input port clocked by vclk_core_clock) | uart_tx_inst.prescale_reg[13]$_SDFFE_PP0P_ | PASS |
| p100_u60 | 6_finish | prescale[0] (input port clocked by vclk_core_clock) | uart_tx_inst.prescale_reg[13]$_SDFFE_PP0P_ | PASS |
| p10_u30 | 6_finish | prescale[0] (input port clocked by vclk_core_clock) | uart_tx_inst.prescale_reg[13]$_SDFFE_PP0P_ | PASS |
| p10_u45 | 6_finish | prescale[0] (input port clocked by vclk_core_clock) | uart_tx_inst.prescale_reg[13]$_SDFFE_PP0P_ | PASS |
| p10_u60 | 6_finish | prescale[0] (input port clocked by vclk_core_clock) | uart_tx_inst.prescale_reg[13]$_SDFFE_PP0P_ | PASS |
| p4_u30 | 6_finish | prescale[0] (input port clocked by vclk_core_clock) | uart_tx_inst.prescale_reg[13]$_SDFFE_PP0P_ | PASS |
| p4_u45 | 6_finish | prescale[0] (input port clocked by vclk_core_clock) | uart_tx_inst.prescale_reg[13]$_SDFFE_PP0P_ | PASS |
| p4_u60 | 6_finish | prescale[0] (input port clocked by vclk_core_clock) | uart_tx_inst.prescale_reg[13]$_SDFFE_PP0P_ | PASS |
| p3_u30 | 6_finish | prescale[0] (input port clocked by vclk_core_clock) | uart_tx_inst.prescale_reg[18]$_SDFFE_PP0P_ | PASS |
| p3_u45 | 6_finish | prescale[1] (input port clocked by vclk_core_clock) | uart_rx_inst.prescale_reg[12]$_SDFFE_PP0P_ | PASS |
| p3_u60 | 6_finish | prescale[1] (input port clocked by vclk_core_clock) | uart_rx_inst.prescale_reg[13]$_SDFFE_PP0P_ | PASS |
| heldout_p2p5_u50 | 6_finish | prescale[5] (input port clocked by vclk_core_clock) | uart_rx_inst.prescale_reg[18]$_SDFFE_PP0P_ | PASS |
| p2.5_u45 | 6_finish | prescale[5] (input port clocked by vclk_core_clock) | uart_tx_inst.prescale_reg[16]$_SDFFE_PP0P_ | PASS |
| p2_u45 | 5_global_route | uart_rx_inst.prescale_reg[9]$_SDFFE_PP0P_ | uart_rx_inst.data_reg[4]$_SDFFCE_PP0P_ | SETUP_FAIL |
