if {$argc != 1} {error "Pass the 35T directory containing 19_eth_udp_loop and 21_top_dual_ov5640_hdmi via -tclargs"}
set vendor [file normalize [lindex $argv 0]]
cd [file dirname [file normalize [info script]]]
set root [file join $vendor 19_eth_udp_loop rtl]
if {![file isfile [file join $root eth_ctrl.v]]} {error "Cannot find 35T example 19_eth_udp_loop under $vendor"}
read_verilog [concat [list $root/arp/arp.v $root/arp/arp_tx.v $root/arp/crc32_d8.v ../fpga_udp_100m/arp_rx.v] [list ../fpga_udp_100m/udp.v ../fpga_udp_100m/udp_tx.v ../fpga_udp_100m/udp_rx.v] $root/eth_ctrl.v stereo_preview.v preview_camera.v ../fpga_udp_100m/fast_ethernet_bridge.v [glob -directory [file join $vendor 21_top_dual_ov5640_hdmi rtl ov5640] *.v]]
read_xdc pins.xdc
synth_design -top stereo_preview -part xc7a35tfgg484-2
opt_design
place_design
route_design
report_timing_summary -file timing.rpt
write_bitstream -force stereo_preview.bit



