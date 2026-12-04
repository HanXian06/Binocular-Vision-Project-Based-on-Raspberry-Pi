//****************************************Copyright (c)***********************************//
//原子哥在线教学平台：www.yuanzige.com
//技术支持：www.openedv.com
//淘宝店铺：http://openedv.taobao.com 
//关注微信公众平台微信号："正点原子"，免费获取ZYNQ & FPGA & STM32 & LINUX资料。
//版权所有，盗版必究。
//Copyright(C) 正点原子 2018-2028
//All rights reserved                                  
//----------------------------------------------------------------------------------------
// File name:           eth_udp_loop
// Last modified Date:  2020/2/18 9:20:14
// Last Version:        V1.0
// Descriptions:        以太网通信UDP通信环回顶层模块
//----------------------------------------------------------------------------------------
// Created by:          正点原子
// Created date:        2020/2/18 9:20:14
// Version:             V1.0
// Descriptions:        The original version
//
//----------------------------------------------------------------------------------------
//****************************************************************************************//

module stereo_preview(    
    input                 sys_clk        ,  

    
    input                 cam_pclk_1     ,  
    input                 cam_vsync_1    ,  
    input                 cam_href_1     ,  
    input   [7:0]         cam_data_1     ,  
    output                cam_rst_n_1    ,  
    output                cam_pwdn_1 ,      
    output                cam_scl_1      ,  
    inout                 cam_sda_1      ,  
    
    input                 cam_pclk_2     ,  
    input                 cam_vsync_2    ,  
    input                 cam_href_2     ,  
    input   [7:0]         cam_data_2     ,  
    output                cam_rst_n_2    ,  
    output                cam_pwdn_2     ,  
    output                cam_scl_2      ,  
    inout                 cam_sda_2      ,  
       
    
    input              sys_rst_n , //系统复位信号，低电平有效 
    //PL以太网RGMII接口   
    input              eth_rxc   , //RGMII接收数据时钟
    input              eth_rx_ctl, //RGMII输入数据有效信号
    input       [3:0]  eth_rxd   , //RGMII输入数据
    output             eth_txc   , //RGMII发送数据时钟    
    output             eth_tx_ctl, //RGMII输出数据有效信号
    output      [3:0]  eth_txd   , //RGMII输出数据          
    output             eth_rst_n   //以太网芯片复位信号，低电平有效   
);
//parameter define
//开发板MAC地址 00-11-22-33-44-55
parameter  BOARD_MAC = 48'h00_11_22_33_44_55;     
//开发板IP地址 192.168.1.10
parameter  BOARD_IP  = {8'd192,8'd168,8'd1,8'd10};  
//目的MAC地址 ff_ff_ff_ff_ff_ff
parameter  DES_MAC   = 48'hff_ff_ff_ff_ff_ff;    
//目的IP地址 192.168.1.102     
parameter  DES_IP    = {8'd192,8'd168,8'd1,8'd102};  
//输入数据IO延时,此处为0,即不延时(如果为n,表示延时n*78ps) 
parameter IDELAY_VALUE = 0;

//wire define
wire          clk_200m   		  ; //用于IO延时的时钟 
								  
wire          gmii_rx_clk		  ; //GMII接收时钟
wire          gmii_rx_dv 		  ; //GMII接收数据有效信号
wire  [7:0]   gmii_rxd   		  ; //GMII接收数据
wire          gmii_tx_clk		  ; //GMII发送时钟
wire          gmii_tx_en 		  ; //GMII发送数据使能信号
wire  [7:0]   gmii_txd   		  ; //GMII发送数据     

wire          arp_gmii_tx_en	  ; //ARP GMII输出数据有效信号 
wire  [7:0]   arp_gmii_txd  	  ; //ARP GMII输出数据
wire          arp_rx_done   	  ; //ARP接收完成信号
wire          arp_rx_type   	  ; //ARP接收类型 0:请求  1:应答
wire  [47:0]  src_mac       	  ; //接收到目的MAC地址
wire  [31:0]  src_ip        	  ; //接收到目的IP地址    
wire          arp_tx_en     	  ; //ARP发送使能信号
wire          arp_tx_type   	  ; //ARP发送类型 0:请求  1:应答
wire  [47:0]  des_mac       	  ; //发送的目标MAC地址
wire  [31:0]  des_ip        	  ; //发送的目标IP地址   
wire          arp_tx_done   	  ; //ARP发送完成信号

wire          udp_gmii_tx_en	  ; //UDP GMII输出数据有效信号 
wire  [7:0]   udp_gmii_txd  	  ; //UDP GMII输出数据
wire          rec_pkt_done  	  ; //UDP单包数据接收完成信号
wire          udp_rec_en    	  ; //UDP接收的数据使能信号
wire  [ 7:0]  udp_rec_data  	  ; //UDP接收的数据
wire  [15:0]  rec_byte_num  	  ; //UDP接收的有效字节数 单位:byte 
wire  [15:0]  tx_byte_num   	  ; //UDP发送的有效字节数 单位:byte 
wire          udp_tx_done   	  ; //UDP发送完成信号
wire          udp_tx_req    	  ; //UDP读数据请求信号
wire  [ 7:0]  udp_tx_data   	  ; //UDP待发送数据
wire          tx_start_en   	  ; //UDP发送开始使能信号
	
wire  [7:0]	  rec_data			  ;
wire		  rec_en			  ;
wire		  tx_req			  ;
wire  [7:0]	  tx_data	    	  ;

//*****************************************************
//**                    main code
//*****************************************************



assign des_mac = src_mac;
assign des_ip = src_ip;
assign eth_rst_n = sys_rst_n;

//MMCM/PLL
  

//GMII接口转RGMII接口
gigabit_reference reference_clk(.clk(sys_clk),.refclk(clk_200m));
gmii_to_rgmii u_bridge(.idelay_clk(clk_200m),
    
        
    .gmii_rx_clk        (gmii_rx_clk ),
    .gmii_rx_dv         (gmii_rx_dv  ),
    .gmii_rxd           (gmii_rxd    ),
    .gmii_tx_clk        (gmii_tx_clk ),
    .gmii_tx_en         (gmii_tx_en  ),
    .gmii_txd           (gmii_txd    ),
            
    .rgmii_rxc          (eth_rxc     ),
    .rgmii_rx_ctl       (eth_rx_ctl  ),
    .rgmii_rxd          (eth_rxd     ),
    .rgmii_txc          (eth_txc     ),
    .rgmii_tx_ctl       (eth_tx_ctl  ),
    .rgmii_txd          (eth_txd     )
);

//ARP通信
arp                                             
   #(
    .BOARD_MAC          (BOARD_MAC),      //参数例化
    .BOARD_IP           (BOARD_IP ),
    .DES_MAC            (DES_MAC  ),
    .DES_IP             (DES_IP   )
    )
   u_arp(
    .rst_n              (sys_rst_n  	  ),
                            
    .gmii_rx_clk        (gmii_rx_clk	  ),
    .gmii_rx_dv         (gmii_rx_dv 	  ),
    .gmii_rxd           (gmii_rxd   	  ),
    .gmii_tx_clk        (gmii_tx_clk	  ),
    .gmii_tx_en         (arp_gmii_tx_en),
    .gmii_txd           (arp_gmii_txd  ),
                            
    .arp_rx_done        (arp_rx_done	  ),
    .arp_rx_type        (arp_rx_type	  ),
    .src_mac            (src_mac    	  ),
    .src_ip             (src_ip     	  ),
    .arp_tx_en          (arp_tx_en  	  ),
    .arp_tx_type        (arp_tx_type	  ),
    .des_mac            (des_mac    	  ),
    .des_ip             (des_ip     	  ),
    .tx_done            (arp_tx_done	  )
);

//UDP通信
udp                                             
   #(
    .BOARD_MAC          (BOARD_MAC),      //参数例化
    .BOARD_IP           (BOARD_IP ),
    .DES_MAC            (DES_MAC  ),
    .DES_IP             (DES_IP   )
    )
   u_udp(
    .rst_n              (sys_rst_n   ),  
    
    .gmii_rx_clk        (gmii_rx_clk ),           
    .gmii_rx_dv         (gmii_rx_dv  ),         
    .gmii_rxd           (gmii_rxd    ),                   
    .gmii_tx_clk        (gmii_tx_clk ), 
    .gmii_tx_en         (udp_gmii_tx_en),         
    .gmii_txd           (udp_gmii_txd),  
        
    .rec_pkt_done       (rec_pkt_done),    
    .rec_en             (udp_rec_en  ),     
    .rec_data           (udp_rec_data),         
    .rec_byte_num       (rec_byte_num),      
    .tx_start_en        (tx_start_en ),        
    .tx_data            (udp_tx_data ),         
    .tx_byte_num        (tx_byte_num ),  
    .des_mac            (des_mac     ),
    .des_ip             (des_ip      ),    
    .tx_done            (udp_tx_done ),        
    .tx_req             (udp_tx_req  )           
); 

//异步FIFO
reg [31:0] command = 0;
reg packet_done = 0;
reg start = 0;
reg capture_toggle = 0, pending = 0;
reg [7:0] frame_id = 0;
reg frame_exists = 0;
wire [1:0] done;
(* ASYNC_REG="TRUE" *) reg [1:0] done_meta=0, done_sync=0;
reg [31:0] header;
reg [10:0] offset=0;
reg [15:0] length=4;
wire [15:0] pixel1,pixel2;
wire [15:0] address={header[7:0],offset[8:1]-8'd2};
reg [7:0] prefix;
reg [1:0] source;
reg low_byte;
wire [15:0] selected_pixel = source==1 ? pixel1 : pixel2;
assign tx_data = source==0 ? prefix : (low_byte ? selected_pixel[7:0] : selected_pixel[15:8]);
assign tx_start_en=start;
assign tx_byte_num=length;
always @(posedge gmii_rx_clk) begin
    done_meta<=done;
    done_sync<=done_meta;
    packet_done<=rec_pkt_done;
    if (udp_rec_en) command<={command[23:0],udp_rec_data};
    start<=0;
    if (pending && done_sync=={2{capture_toggle}}) pending<=0;
    if (packet_done && rec_byte_num==4 && command[31:24]==8'h47) begin
        start<=1;
        offset<=0;
        header<=command;
        length<=4;
        if(command[15:8]==8'h43 && !pending) begin
            if(!frame_exists || frame_id!=command[23:16]) begin
                frame_id<=command[23:16];
                frame_exists<=1;
                pending<=1;
                capture_toggle<=~capture_toggle;
            end
        end
        if(command[15:8]==8'h52) begin
            if(frame_exists && !pending && frame_id==command[23:16] && command[7:0]<192)
                length<=1028;
            else header[15:8]<=8'h42;
        end
    end
    if(tx_req) begin
        low_byte<=offset[0];
        offset<=offset+1'b1;
        if(offset<4) begin
            source<=0;
            case(offset)
                0: prefix<=header[31:24];
                1: prefix<=header[23:16];
                2: prefix<=header[15:8];
                3: prefix<=header[7:0];
            endcase
        end else source<=offset<516 ? 1 : 2;
    end
end

//以太网控制模块
eth_ctrl u_eth_ctrl(
    .clk            	(gmii_rx_clk	 ),
    .rst_n          	(sys_rst_n		 ),
										 
    .arp_rx_done    	(arp_rx_done   	 ),
    .arp_rx_type    	(arp_rx_type   	 ),
    .arp_tx_en      	(arp_tx_en     	 ),
    .arp_tx_type    	(arp_tx_type   	 ),
    .arp_tx_done    	(arp_tx_done   	 ),
    .arp_gmii_tx_en 	(arp_gmii_tx_en	 ),
    .arp_gmii_txd   	(arp_gmii_txd  	 ),
	
    .udp_tx_start_en	(tx_start_en   	 ),
    .udp_tx_done    	(udp_tx_done   	 ),    
    .udp_gmii_tx_en 	(udp_gmii_tx_en	 ),
    .udp_gmii_txd   	(udp_gmii_txd  	 ),
										 
	.udp_rec_data		(udp_rec_data	 ),		
	.udp_rec_en			(udp_rec_en		 ),    
	.udp_tx_req			(udp_tx_req		 ),    
	.udp_tx_data		(udp_tx_data	 ),		
										 
	.rec_data			(rec_data	     ),	
	.rec_en	        	(rec_en	         ),
    .tx_req	        	(tx_req	         ),
	.tx_data	    	(tx_data	     ),
										 
    .gmii_tx_en     	(gmii_tx_en    	 ),
    .gmii_txd       	(gmii_txd      	 )
);
	

preview_camera camera1 (.sys_clk(sys_clk),.rst_n(sys_rst_n),.pclk(cam_pclk_1),.vs(cam_vsync_1),.href(cam_href_1),.data(cam_data_1),.scl(cam_scl_1),.sda(cam_sda_1),.pwdn(cam_pwdn_1),.reset_out(cam_rst_n_1),.request(capture_toggle),.done(done[0]),.rd_clk(gmii_rx_clk),.addr(address),.pixel(pixel1));

preview_camera camera2 (.sys_clk(sys_clk),.rst_n(sys_rst_n),.pclk(cam_pclk_2),.vs(cam_vsync_2),.href(cam_href_2),.data(cam_data_2),.scl(cam_scl_2),.sda(cam_sda_2),.pwdn(cam_pwdn_2),.reset_out(cam_rst_n_2),.request(capture_toggle),.done(done[1]),.rd_clk(gmii_rx_clk),.addr(address),.pixel(pixel2));
endmodule

