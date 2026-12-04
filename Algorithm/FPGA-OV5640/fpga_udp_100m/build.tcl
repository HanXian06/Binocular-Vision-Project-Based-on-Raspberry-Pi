if {$argc != 1} {error "Pass the 35T directory containing 19_eth_udp_loop and 21_top_dual_ov5640_hdmi via -tclargs"}
set vendor [file normalize [lindex $argv 0]]
cd [file dirname [file normalize [info script]]]
set root [file join $vendor 19_eth_udp_loop rtl]
if {![file isfile [file join $root eth_ctrl.v]]} {error "Cannot find 35T example 19_eth_udp_loop under $vendor"}
read_verilog [concat [list $root/arp/arp.v $root/arp/arp_tx.v $root/arp/crc32_d8.v arp_rx.v] [list udp.v udp_tx.v udp_rx.v] $root/eth_ctrl.v eth_udp_loop.v fast_ethernet_bridge.v]
read_xdc pins.xdc
synth_design -top eth_udp_loop -part xc7a35tfgg484-2
opt_design
place_design
route_design
report_timing_summary -file timing.rpt
write_bitstream -force eth_udp_loop_100m.bit


