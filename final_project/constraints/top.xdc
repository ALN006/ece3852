## ============================================================================
## top.xdc : constraints for `top` on the RealDigital Urbana (XC7S50-CSGA324-1)
##
## Port summary (from top.sv):
##   clk                              100 MHz oscillator
##   reset                            on-board push button BTN0
##   buttons[0][5:0], buttons[1][5:0] external buttons on PMOD A / PMOD B
##   hdmi_tmds_clk_{p,n}              HDMI TX clock pair
##   hdmi_tmds_tx_{p,n}[2:0]          HDMI TX data pairs (0=blue, 1=green, 2=red)
## ============================================================================

## ---- Configuration / bank voltage ----------------------------------------
set_property CFGBVS VCCO         [current_design]
set_property CONFIG_VOLTAGE 3.3  [current_design]
set_property BITSTREAM.CONFIG.UNUSEDPIN PULLUP [current_design]
set_property BITSTREAM.GENERAL.COMPRESS TRUE   [current_design]

## ---- 100 MHz system clock -------------------------------------------------
set_property -dict {PACKAGE_PIN N15 IOSTANDARD LVCMOS33} [get_ports clk]
create_clock -add -name sys_clk_pin -period 10.000 -waveform {0 5} [get_ports clk]

## ---- Reset: on-board push button BTN0 (active high) ----------------------
set_property PACKAGE_PIN J2 [get_ports reset]
set_property IOSTANDARD LVCMOS25 [get_ports reset]

## ---- Paddle buttons on the PMOD headers ----------------------------------
## Paddle 0 -> PMOD A, signals 0-5  (PMOD pins 1-4, 7, 8)
## Paddle 1 -> PMOD B, signals 0-5  (PMOD pins 1-4, 7, 8)
## PULLDOWN assumes each button connects the pin to 3V3 when pressed
## (active high). If you wire buttons to GND instead, change PULLDOWN to
## PULLUP and invert the logic in your design.

# Paddle 0 : PMOD A
set_property -dict {PACKAGE_PIN F14 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[0][0]}]
set_property -dict {PACKAGE_PIN F15 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[0][1]}]
set_property -dict {PACKAGE_PIN H13 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[0][2]}]
set_property -dict {PACKAGE_PIN H14 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[0][3]}]
set_property -dict {PACKAGE_PIN J13 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[0][4]}]
set_property -dict {PACKAGE_PIN J14 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[0][5]}]

# Paddle 1 : PMOD B
set_property -dict {PACKAGE_PIN H18 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][0]}]
set_property -dict {PACKAGE_PIN G18 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][1]}]
set_property -dict {PACKAGE_PIN K14 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][2]}]
set_property -dict {PACKAGE_PIN J15 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][3]}]
set_property -dict {PACKAGE_PIN H16 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][4]}]
set_property -dict {PACKAGE_PIN H17 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][5]}]

## ---- On-board HDMI TX (TMDS_33) ------------------------------------------
set_property -dict {PACKAGE_PIN U16 IOSTANDARD TMDS_33} [get_ports hdmi_tmds_clk_p]
set_property -dict {PACKAGE_PIN V17 IOSTANDARD TMDS_33} [get_ports hdmi_tmds_clk_n]

set_property -dict {PACKAGE_PIN U17 IOSTANDARD TMDS_33} [get_ports {hdmi_tmds_tx_p[0]}]
set_property -dict {PACKAGE_PIN U18 IOSTANDARD TMDS_33} [get_ports {hdmi_tmds_tx_n[0]}]
set_property -dict {PACKAGE_PIN R16 IOSTANDARD TMDS_33} [get_ports {hdmi_tmds_tx_p[1]}]
set_property -dict {PACKAGE_PIN R17 IOSTANDARD TMDS_33} [get_ports {hdmi_tmds_tx_n[1]}]
set_property -dict {PACKAGE_PIN R14 IOSTANDARD TMDS_33} [get_ports {hdmi_tmds_tx_p[2]}]
set_property -dict {PACKAGE_PIN T14 IOSTANDARD TMDS_33} [get_ports {hdmi_tmds_tx_n[2]}]

set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_a[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_a[2]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_a[1]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_a[0]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_b[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_b[2]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_b[1]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_b[0]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_a[7]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_a[6]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_a[5]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_a[4]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_a[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_a[2]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_a[1]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_a[0]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_b[7]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_b[6]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_b[5]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_b[4]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_b[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_b[2]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_b[1]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_b[0]}]
set_property PACKAGE_PIN G6 [get_ports {hex_grid_a[0]}]
set_property PACKAGE_PIN H6 [get_ports {hex_grid_a[1]}]
set_property PACKAGE_PIN C3 [get_ports {hex_grid_a[2]}]
set_property PACKAGE_PIN B3 [get_ports {hex_grid_a[3]}]
set_property PACKAGE_PIN E6 [get_ports {hex_seg_a[0]}]
set_property PACKAGE_PIN B4 [get_ports {hex_seg_a[1]}]
set_property PACKAGE_PIN D5 [get_ports {hex_seg_a[2]}]
set_property PACKAGE_PIN C5 [get_ports {hex_seg_a[3]}]
set_property PACKAGE_PIN D7 [get_ports {hex_seg_a[4]}]
set_property PACKAGE_PIN D6 [get_ports {hex_seg_a[5]}]
set_property PACKAGE_PIN C4 [get_ports {hex_seg_a[6]}]
set_property PACKAGE_PIN B5 [get_ports {hex_seg_a[7]}]
set_property PACKAGE_PIN F3 [get_ports {hex_seg_b[0]}]
set_property PACKAGE_PIN G5 [get_ports {hex_seg_b[1]}]
set_property PACKAGE_PIN J3 [get_ports {hex_seg_b[2]}]
set_property PACKAGE_PIN H4 [get_ports {hex_seg_b[3]}]
set_property PACKAGE_PIN F4 [get_ports {hex_seg_b[4]}]
set_property PACKAGE_PIN H3 [get_ports {hex_seg_b[5]}]
set_property PACKAGE_PIN E5 [get_ports {hex_seg_b[6]}]
set_property PACKAGE_PIN J4 [get_ports {hex_seg_b[7]}]
set_property PACKAGE_PIN E4 [get_ports {hex_grid_b[0]}]
set_property PACKAGE_PIN E3 [get_ports {hex_grid_b[1]}]
set_property PACKAGE_PIN F5 [get_ports {hex_grid_b[2]}]
set_property PACKAGE_PIN H5 [get_ports {hex_grid_b[3]}]