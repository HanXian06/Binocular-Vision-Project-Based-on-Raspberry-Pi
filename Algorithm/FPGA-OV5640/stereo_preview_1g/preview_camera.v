module preview_camera(input sys_clk,rst_n,pclk,vs,href,input [7:0] data,
    output scl,inout sda,output pwdn,reset_out,input request,output reg done=0,
    input rd_clk,input [15:0] addr, output [15:0] pixel);
    wire frame, valid;
    wire [15:0] rgb;
    reg [19:0] startup=0;
    always @(posedge sys_clk) begin
        if(!rst_n) startup<=0;
        else if(!startup[19]) startup<=startup+1'b1;
    end
    ov5640_dri driver(.clk(sys_clk),.rst_n(startup[19]),.cam_pclk(pclk),
        .cam_vsync(vs),.cam_href(href),.cam_data(data),.cam_rst_n(reset_out),
        .cam_pwdn(pwdn),.cam_scl(scl),.cam_sda(sda),.capture_start(1'b1),
        .cmos_h_pixel(13'd512),.cmos_v_pixel(13'd384),.total_h_pixel(13'd2240),
        .total_v_pixel(13'd1272),.cmos_frame_vsync(frame),
        .cmos_frame_valid(valid),.cmos_frame_data(rgb));
    (* ASYNC_REG="TRUE" *) reg request_meta=0,request_sync=0;
    reg last_frame=0, active=0, token=0;
    reg [8:0] x=0;
    reg [9:0] y=0;
    wire [15:0] write_address = {y[8:1],x[8:1]};
    wire write_enable = active && valid && !(frame && !last_frame) && !x[0] && !y[0];
    always @(posedge pclk) begin
        request_meta<=request;
        request_sync<=request_meta;
        last_frame<=frame;
        if(frame && !last_frame) begin
            active<=request_sync!=done;
            token<=request_sync;
            x<=0;
            y<=0;
        end else if(active && valid) begin

            x<=x+1'b1;
            if(x==511) begin
                y<=y+1'b1;
                if(y==383) begin active<=0; done<=token; end
            end
        end
    end
    // 24 banks per eye. Each bank fits in one 7-series 36-Kbit BRAM.
    wire [15:0] bank_pixel [0:23];
    reg [4:0] read_bank;
    always @(posedge rd_clk) read_bank <= addr[15:11];
    assign pixel = bank_pixel[read_bank];
    genvar bank;
    for (bank=0; bank<24; bank=bank+1) begin: frame_bank
        (* ram_style="block" *) reg [15:0] memory [0:2047];
        reg [15:0] value;
        always @(posedge pclk)
            if (write_enable && write_address[15:11] == bank)
                memory[write_address[10:0]] <= rgb;
        always @(posedge rd_clk) value <= memory[addr[10:0]];
        assign bank_pixel[bank] = value;
    end
endmodule


