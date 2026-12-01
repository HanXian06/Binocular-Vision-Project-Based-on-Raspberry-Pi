# 厂家配套资料

来源为正点原子达芬奇 Lite 开发板配套资料包。路径 35T/ 保留厂家实验编号；原文档和源文件保留其原有声明。

| 文件或目录 | 用途 |
|---|---|
| [达芬奇 Lite FPGA 开发指南](【正点原子】达芬奇-lite之FPGA开发指南V1.0.pdf) | 第 22 章查 UDP 回环，第 24 章查双目采集。图 24.5.1（书内第 914 页）用于核对 J6 接线和 Bank16 电压 |
| [板卡原理图](Davinci_Lite_1V0.pdf) 与 [IO 引脚分配表](达芬奇Lite开发板IO引脚分配表.xlsx) | 核对网口、摄像头接口和 FPGA 引脚 |
| [OV5640 数据手册](<OV5640_CSP3_DS_2.01_Ruisipusheng(包含寄存器说明）.pdf>) | 对照摄像头输出尺寸、像素格式及颜色控制寄存器 |
| [19_eth_udp_loop/rtl](35T/19_eth_udp_loop/rtl/) | 原厂以太网、ARP、UDP 与千兆 GMII/RGMII 实现 |
| [21_top_dual_ov5640_hdmi/rtl/ov5640](35T/21_top_dual_ov5640_hdmi/rtl/ov5640/) | 原厂摄像头初始化、I²C 和像素采集模块 |

从本仓库复现时可直接将本目录的 35T 作为 Vivado 构建参数；也可指向自己解压的同版资料。

