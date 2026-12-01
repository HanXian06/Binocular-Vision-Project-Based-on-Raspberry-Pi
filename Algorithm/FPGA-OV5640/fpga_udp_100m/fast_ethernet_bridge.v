module fast_ethernet_bridge(
    input rgmii_rxc, rgmii_rx_ctl,
    input [3:0] rgmii_rxd,
    output rgmii_txc, output rgmii_tx_ctl,
    output [3:0] rgmii_txd,
    output gmii_rx_clk, gmii_tx_clk, gmii_rx_dv,
    output reg [7:0] gmii_rxd = 0,
    input gmii_tx_en, input [7:0] gmii_txd
);
    wire phy_clk;
    BUFG phy_buffer(.I(rgmii_rxc), .O(phy_clk));
    reg byte_phase = 0;
    always @(posedge phy_clk) byte_phase <= ~byte_phase;
    BUFG byte_buffer(.I(byte_phase), .O(gmii_rx_clk));
    assign gmii_tx_clk = gmii_rx_clk;

    reg in_body = 0;
    reg high_next = 0;
    reg [3:0] low_nibble = 0;
    reg [1:0] complete = 0;
    always @(posedge phy_clk) begin
        complete <= {complete[0], rgmii_rx_ctl && high_next};
        if (!rgmii_rx_ctl) begin
            high_next <= 0;
            in_body <= 0;
        end else if (!in_body && rgmii_rxd == 4'hd) begin
            in_body <= 1;
            high_next <= 0;
            complete <= {complete[0], 1'b1};
            gmii_rxd <= 8'hd5;
        end
        else begin
            high_next <= ~high_next;
            if (high_next) gmii_rxd <= {rgmii_rxd, low_nibble};
            else low_nibble <= rgmii_rxd;
        end
    end
    assign gmii_rx_dv = |complete;

    // Forward the PHY clock and duplicate each MII nibble on both RGMII edges.
    ODDR #(.DDR_CLK_EDGE("SAME_EDGE")) tx_clock(
        .C(phy_clk), .CE(1'b1), .D1(1'b1), .D2(1'b0),
        .R(1'b0), .S(1'b0), .Q(rgmii_txc));
    wire [3:0] nibble = byte_phase ? gmii_txd[3:0] : gmii_txd[7:4];
    ODDR #(.DDR_CLK_EDGE("SAME_EDGE")) tx_en_ddr(
        .C(phy_clk), .CE(1'b1), .D1(gmii_tx_en), .D2(gmii_tx_en),
        .R(1'b0), .S(1'b0), .Q(rgmii_tx_ctl));
    genvar i;
    for (i=0; i<4; i=i+1) begin: data_pins
        ODDR #(.DDR_CLK_EDGE("SAME_EDGE")) tx_data_ddr(
            .C(phy_clk), .CE(1'b1), .D1(nibble[i]), .D2(nibble[i]),
            .R(1'b0), .S(1'b0), .Q(rgmii_txd[i]));
    end 
endmodule

// Both FIFO ports use the same MAC byte clock in the vendor top level.
// Standard synchronous read matches the original Standard_FIFO IP.
module async_fifo_2048x8b(input rst, wr_clk, rd_clk, wr_en, rd_en,
    input [7:0] din, output reg [7:0] dout, output full, empty);
    reg [7:0] memory [0:2047];
    reg [11:0] write_pointer = 0, read_pointer = 0;
    assign empty = write_pointer == read_pointer;
    assign full = (write_pointer ^ read_pointer) == 12'h800;
    always @(posedge wr_clk) begin
        if (rst) begin
            write_pointer <= 0;
            read_pointer <= 0;
        end else begin
            if (wr_en && !full) begin
                memory[write_pointer[10:0]] <= din;
                write_pointer <= write_pointer + 1'b1;
            end
            if (rd_en && !empty) begin
                dout <= memory[read_pointer[10:0]];
                read_pointer <= read_pointer + 1'b1;
            end
        end
    end
endmodule

