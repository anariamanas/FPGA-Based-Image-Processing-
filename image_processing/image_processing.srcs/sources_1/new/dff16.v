`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 21.10.2025 20:42:59
// Design Name: 
// Module Name: dff16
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


// ============================================================
// 16-bit D Flip-Flop
// ============================================================
module dff16(input clk, input [15:0] d, output reg [15:0] q);
    always @(posedge clk)
        q <= d;
endmodule
