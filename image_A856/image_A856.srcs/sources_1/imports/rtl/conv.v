`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/31/2020 10:09:05 PM
// Design Name: 
// Module Name: conv
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


//============================================================
// Structural Design of 3x3 Convolution Block
//============================================================
module conv (
    input        i_clk,
    input  [71:0] i_pixel_data,          // 9 pixels (each 8 bits)
    input        i_pixel_data_valid,
    output [7:0] o_convolved_data,
    output       o_convolved_data_valid
);

    // --------------------------------------------------------
    // Internal wires
    // --------------------------------------------------------
    wire [7:0]  kernel [8:0];
    wire [7:0]  pixel   [8:0];
    wire [15:0] mult_out [8:0];
    wire [15:0] sum_stage1 [3:0];
    wire [15:0] sum_stage2 [1:0];
    wire [15:0] sum_final;
    wire [15:0] div_out;

    wire        multDataValid;
    wire        sumDataValid;

    // --------------------------------------------------------
    // 1. Constant kernel initialization (each = 8'd1)
    // --------------------------------------------------------
    assign kernel[0]=8'd1; assign kernel[1]=8'd1; assign kernel[2]=8'd1;
    assign kernel[3]=8'd1; assign kernel[4]=8'd1; assign kernel[5]=8'd1;
    assign kernel[6]=8'd1; assign kernel[7]=8'd1; assign kernel[8]=8'd1;

    // --------------------------------------------------------
    // 2. Split pixel data input (behaviorally unpacked)
    // --------------------------------------------------------
    genvar i;
    generate
        for(i=0;i<9;i=i+1) begin : PIXELS
            assign pixel[i] = i_pixel_data[i*8 +: 8];
        end
    endgenerate

    // --------------------------------------------------------
    // 3. Multipliers (9 parallel multiplications)
    // --------------------------------------------------------
    generate
        for(i=0;i<9;i=i+1) begin : MULT_BLOCK
            EightBitArrayMultiplier_0 MULT_UNIT(
                .a(kernel[i]),
                .b(pixel[i]),
                .sum(mult_out[i])
            );
        end
    endgenerate

    // Register multiplication valid signal
    dff mult_valid_ff(.clk(i_clk), .d(i_pixel_data_valid), .q(multDataValid));

    // --------------------------------------------------------
    // 4. Adder Tree (Wallace-style reduction)
    // --------------------------------------------------------
    // Stage 1: Pairwise additions
    adder16 ADD1(mult_out[0], mult_out[1], sum_stage1[0]);
    adder16 ADD2(mult_out[2], mult_out[3], sum_stage1[1]);
    adder16 ADD3(mult_out[4], mult_out[5], sum_stage1[2]);
    adder16 ADD4(mult_out[6], mult_out[7], sum_stage1[3]);

    // Stage 2: Reduce further
    adder16 ADD5(sum_stage1[0], sum_stage1[1], sum_stage2[0]);
    adder16 ADD6(sum_stage1[2], sum_stage1[3], sum_stage2[1]);

    // Stage 3: Final sum with last multiplier
    adder16 ADD7(sum_stage2[0], sum_stage2[1], sum_final);
    adder16 ADD8(sum_final, mult_out[8], div_out);  // total sum = 9 multiplications

    // --------------------------------------------------------
    // 5. Registers for pipelining
    // --------------------------------------------------------
    wire [15:0] sumData;
    dff16 SUM_REG(.clk(i_clk), .d(div_out), .q(sumData));

    dff SUM_VALID(.clk(i_clk), .d(multDataValid), .q(sumDataValid));

    // --------------------------------------------------------
    // 6. Divide-by-9 stage (integer division approximation)
    // --------------------------------------------------------
    wire [7:0] conv_result;
    assign conv_result = sumData / 9;  // can be replaced by custom divider if required

    // Output registers
    dff8 OUT_DATA(.clk(i_clk), .d(conv_result), .q(o_convolved_data));
    dff OUT_VALID(.clk(i_clk), .d(sumDataValid), .q(o_convolved_data_valid));

endmodule
