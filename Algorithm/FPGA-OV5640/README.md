# 达芬奇 Lite 35T 双目网口采集

本目录记录 FPGA 采集路线截至 2026-12-01 的实板进展。硬件为 XC7A35T、双目 OV5640 和百兆 USB 网卡；电脑端为 Windows。目标是通过网线看到两路真实彩色画面。树莓派的标定参数对应另一组相机，接入测距算法前需对这套模组重新标定，并验证左右通道对应关系与曝光同步。

## 开始前先选网口

请先看[Windows 网口速度与选版](网口速度与选版.md)。百兆版已通过实板验收；另提供每路 256 × 192 的千兆开发版，等具备千兆链路后验收。以下实拍和测试数据均来自百兆版。

厂家文档、原理图、引脚表和构建所用原始 RTL 见 [vendor 资料索引](vendor/README.md)。在本目录的 Vivado 环境中执行下面命令可离线生成千兆程序：

```powershell
vivado -mode batch -source stereo_preview_1g/build.tcl
```
## 从原始资料到画面

1. 下载本仓库或本目录完整文件。使用 Vivado 2019.1 和带 Tkinter 的 Python 3，在终端运行 `python -m tkinter` 检查图形环境。
2. 按[接线与上电手册](stereo_preview/上电到双目预览.md)准备 35T 实物板，确认 J6 方向和 Bank16 电压。
3. 初次接板建议先下载 [百兆回环 bit](fpga_udp_100m/eth_udp_loop_100m.bit)。电脑有线网卡设 192.168.1.102/24，在 PowerShell 运行下面的脚本。三个 PASS 表示电脑收到了板子逐字节相同的回包。
4. 然后通过 Hardware Manager 下载 [RGB565 预览 bit](stereo_preview/stereo_preview.bit)，双击 [Windows 启动器](stereo_preview/start_preview.cmd)。遮住两颗镜头中的一颗，检查对应半屏是否随之变化。

从本目录运行：

```powershell
.\fpga_udp_100m\test_echo.ps1
```

## 数据如何变成画面

原厂 OV5640 驱动按每路 512 × 768 输出 RGB565。每隔四行、四列保留一个原始像素，每路得到 128 × 192。两路分别写入片上双端口 RAM，每组共 96 KiB。电脑请求抓帧后等待两路都写完，再按行读取冻结的缓存。每行先发通道 1，再发通道 2；4 字节包头后是 512 字节像素，高字节在前。电脑按红 5 位、绿 6 位、蓝 5 位解码，组合为 256 × 192，再放大显示。

采集端见 [preview_camera.v](stereo_preview/preview_camera.v)，帧控制与按行传输见 [stereo_preview.v](stereo_preview/stereo_preview.v)，主机端见 [viewer.py](stereo_preview/viewer.py)。百兆接口和 ARP/UDP 模块位于相邻的 fpga_udp_100m 目录，两个工程共用。

## 从厂家资料重新构建

预编译程序可直接用于上述板型。要修改 RTL，请从正点原子达芬奇 Lite 配套资料解压 **35T** 源码包。在解压结果中找到**同时包含**下列两个实验的那一层目录，作为 VENDOR_35T。

```text
VENDOR_35T/
  19_eth_udp_loop/rtl/               # ARP、CRC、收发控制
  21_top_dual_ov5640_hdmi/rtl/ov5640/ # 配置寄存器、I²C、像素采集
```

打开配置过 Vivado 2019.1 环境的 PowerShell，在本目录执行。把示例路径替换为自己的解压位置。脚本将 .bit 写回对应子目录。

```powershell
$vendor = 'E:/DavinciLite/35T'
vivado -mode batch -source fpga_udp_100m/build.tcl -tclargs $vendor
vivado -mode batch -source stereo_preview/build.tcl -tclargs $vendor
```

厂家示例的原始模块按上述相对目录引用。改编 RTL 保留原文件中的作者及版权声明。

## 实板验收

百兆回环测试通过 5、64 和 512 字节载荷。RGB565 预览连续收到三组双目帧，各通道每帧记录到 1182 至 1381 个不同像素值。以下为一次实拍，便于对照拼接方向和画面格式。每路提高到 256 × 384 是后续方案，目前发布的程序输出每路 128 × 192。

![35T 百兆 RGB565 双目实拍](stereo_preview/RGB565双目实拍.png)

