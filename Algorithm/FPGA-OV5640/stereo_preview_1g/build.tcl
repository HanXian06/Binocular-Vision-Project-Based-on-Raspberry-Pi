set here [file dirname [file normalize [info script]]]
set vendor [file normalize [file join $here ../vendor/35T]]
if {$argc == 1} {set vendor [file normalize [lindex $argv 0]]}
set root [file join $vendor 19_eth_udp_loop rtl]
cd $here
set shared ../fpga_udp_100m
read_verilog [concat [glob -directory $root/gmii_to_rgmii *.v] [glob -directory $vendor/21_top_dual_ov5640_hdmi/rtl/ov5640 *.v] [list $root/arp/arp.v $root/arp/arp_tx.v $root/arp/crc32_d8.v $shared/arp_rx.v $shared/udp.v $shared/udp_tx.v $shared/udp_rx.v $root/eth_ctrl.v stereo_preview.v preview_camera.v gigabit_reference.v]]
read_xdc pins.xdc
synth_design -top stereo_preview -part xc7a35tfgg484-2
opt_design
place_design
phys_opt_design
route_design
report_utilization -file utilization.rpt
report_timing_summary -file timing.rpt
write_bitstream -force stereo_preview_1g.bit

