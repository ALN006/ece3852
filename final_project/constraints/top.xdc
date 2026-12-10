## ---- 100 MHz system clock -------------------------------------------------
set_property PACKAGE_PIN N15 [get_ports clk]
set_property IOSTANDARD LVCMOS33 [get_ports clk]
create_clock -period 10.000 [get_ports clk]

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
set_property -dict {PACKAGE_PIN J13 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[0][3]}]
set_property -dict {PACKAGE_PIN J14 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[0][4]}]
set_property -dict {PACKAGE_PIN E14 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[0][5]}]

# Paddle 1 : PMOD B
set_property -dict {PACKAGE_PIN H18 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][0]}]
set_property -dict {PACKAGE_PIN G18 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][1]}]
set_property -dict {PACKAGE_PIN K14 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][2]}]
set_property -dict {PACKAGE_PIN H16 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][3]}]
set_property -dict {PACKAGE_PIN H17 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][4]}]
set_property -dict {PACKAGE_PIN K16 IOSTANDARD LVCMOS33 PULLTYPE PULLDOWN} [get_ports {buttons[1][5]}]

# On-board LEDs
set_property -dict {PACKAGE_PIN C13 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN C14 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN D14 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN D15 IOSTANDARD LVCMOS33} [get_ports {led[3]}]
set_property -dict {PACKAGE_PIN D16 IOSTANDARD LVCMOS33} [get_ports {led[4]}]
set_property -dict {PACKAGE_PIN F18 IOSTANDARD LVCMOS33} [get_ports {led[5]}]
set_property -dict {PACKAGE_PIN E17 IOSTANDARD LVCMOS33} [get_ports {led[6]}]
set_property -dict {PACKAGE_PIN D17 IOSTANDARD LVCMOS33} [get_ports {led[7]}]
set_property -dict {PACKAGE_PIN C17 IOSTANDARD LVCMOS33} [get_ports {led[8]}]
set_property -dict {PACKAGE_PIN B18 IOSTANDARD LVCMOS33} [get_ports {led[9]}]
set_property -dict {PACKAGE_PIN A17 IOSTANDARD LVCMOS33} [get_ports {led[10]}]
set_property -dict {PACKAGE_PIN B17 IOSTANDARD LVCMOS33} [get_ports {led[11]}]
set_property -dict {PACKAGE_PIN C18 IOSTANDARD LVCMOS33} [get_ports {led[12]}]
set_property -dict {PACKAGE_PIN D18 IOSTANDARD LVCMOS33} [get_ports {led[13]}]
set_property -dict {PACKAGE_PIN E18 IOSTANDARD LVCMOS33} [get_ports {led[14]}]
set_property -dict {PACKAGE_PIN G17 IOSTANDARD LVCMOS33} [get_ports {led[15]}]

## ---- On-board HDMI TX (TMDS_33) ------------------------------------------
#HDMI Signals
set_property -dict { PACKAGE_PIN V17   IOSTANDARD TMDS_33 } [get_ports {hdmi_tmds_clk_n}]
set_property -dict { PACKAGE_PIN U16   IOSTANDARD TMDS_33 } [get_ports {hdmi_tmds_clk_p}]

set_property -dict { PACKAGE_PIN U18   IOSTANDARD TMDS_33  } [get_ports {hdmi_tmds_data_n[0]}]
set_property -dict { PACKAGE_PIN R17   IOSTANDARD TMDS_33  } [get_ports {hdmi_tmds_data_n[1]}]
set_property -dict { PACKAGE_PIN T14   IOSTANDARD TMDS_33  } [get_ports {hdmi_tmds_data_n[2]}]
                                    
set_property -dict { PACKAGE_PIN U17   IOSTANDARD TMDS_33  } [get_ports {hdmi_tmds_data_p[0]}]
set_property -dict { PACKAGE_PIN R16   IOSTANDARD TMDS_33  } [get_ports {hdmi_tmds_data_p[1]}]
set_property -dict { PACKAGE_PIN R14   IOSTANDARD TMDS_33  } [get_ports {hdmi_tmds_data_p[2]}]


set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_left[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_left[2]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_left[1]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_left[0]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_right[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_right[2]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_right[1]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_grid_right[0]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_left[7]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_left[6]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_left[5]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_left[4]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_left[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_left[2]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_left[1]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_left[0]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_right[7]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_right[6]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_right[5]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_right[4]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_right[3]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_right[2]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_right[1]}]
set_property IOSTANDARD LVCMOS25 [get_ports {hex_seg_right[0]}]
set_property PACKAGE_PIN G6 [get_ports {hex_grid_left[0]}]
set_property PACKAGE_PIN H6 [get_ports {hex_grid_left[1]}]
set_property PACKAGE_PIN C3 [get_ports {hex_grid_left[2]}]
set_property PACKAGE_PIN B3 [get_ports {hex_grid_left[3]}]
set_property PACKAGE_PIN E6 [get_ports {hex_seg_left[0]}]
set_property PACKAGE_PIN B4 [get_ports {hex_seg_left[1]}]
set_property PACKAGE_PIN D5 [get_ports {hex_seg_left[2]}]
set_property PACKAGE_PIN C5 [get_ports {hex_seg_left[3]}]
set_property PACKAGE_PIN D7 [get_ports {hex_seg_left[4]}]
set_property PACKAGE_PIN D6 [get_ports {hex_seg_left[5]}]
set_property PACKAGE_PIN C4 [get_ports {hex_seg_left[6]}]
set_property PACKAGE_PIN B5 [get_ports {hex_seg_left[7]}]
set_property PACKAGE_PIN F3 [get_ports {hex_seg_right[0]}]
set_property PACKAGE_PIN G5 [get_ports {hex_seg_right[1]}]
set_property PACKAGE_PIN J3 [get_ports {hex_seg_right[2]}]
set_property PACKAGE_PIN H4 [get_ports {hex_seg_right[3]}]
set_property PACKAGE_PIN F4 [get_ports {hex_seg_right[4]}]
set_property PACKAGE_PIN H3 [get_ports {hex_seg_right[5]}]
set_property PACKAGE_PIN E5 [get_ports {hex_seg_right[6]}]
set_property PACKAGE_PIN J4 [get_ports {hex_seg_right[7]}]
set_property PACKAGE_PIN E4 [get_ports {hex_grid_right[0]}]
set_property PACKAGE_PIN E3 [get_ports {hex_grid_right[1]}]
set_property PACKAGE_PIN F5 [get_ports {hex_grid_right[2]}]
set_property PACKAGE_PIN H5 [get_ports {hex_grid_right[3]}]
