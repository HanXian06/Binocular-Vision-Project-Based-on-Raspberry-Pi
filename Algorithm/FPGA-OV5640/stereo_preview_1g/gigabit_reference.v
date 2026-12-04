module gigabit_reference(input clk, output refclk);
    wire feedback, feedback_global, raw;
    MMCME2_BASE #(.CLKIN1_PERIOD(20.0), .CLKFBOUT_MULT_F(20.0),
                  .DIVCLK_DIVIDE(1), .CLKOUT0_DIVIDE_F(5.0)) mmcm(
        .CLKIN1(clk), .RST(1'b0), .PWRDWN(1'b0), .CLKFBIN(feedback_global),
        .CLKFBOUT(feedback), .CLKOUT0(raw));
    BUFG feedback_buffer(.I(feedback),.O(feedback_global));
    BUFG ref_buffer(.I(raw),.O(refclk));
endmodule
