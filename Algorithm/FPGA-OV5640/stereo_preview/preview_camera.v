module preview_camera(input sys_clk,rst_n,pclk,vs,href,input [7:0] data,
    output scl,inout sda,output pwdn,reset_out,input request,output reg done=0,
    input rd_clk,input [14:0] addr, output reg [15:0] pixel);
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
        .cmos_h_pixel(13'd512),.cmos_v_pixel(13'd768),.total_h_pixel(13'd2240),
        .total_v_pixel(13'd1272),.cmos_frame_vsync(frame),
        .cmos_frame_valid(valid),.cmos_frame_data(rgb));
    (* ASYNC_REG="TRUE" *) reg request_meta=0,request_sync=0;
    reg last_frame=0, active=0, token=0;
    reg [8:0] x=0;
    reg [9:0] y=0;
    (* ram_style="block" *) reg [15:0] memory[0:24575];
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
            if(x[1:0]==0 && y[1:0]==0)
                memory[{y[9:2],x[8:2]}]<=rgb;
            x<=x+1'b1;
            if(x==511) begin
                y<=y+1'b1;
                if(y==767) begin active<=0; done<=token; end
            end
        end
    end
    always @(posedge rd_clk) pixel<=memory[addr];
endmodule
