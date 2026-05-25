`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date:    08:24:58 06/18/2019 
// Design Name: 
// Module Name:    uart 
// Project Name: 
// Target Devices: 
// Tool versions: 
// Description: 
//
// Dependencies: 
//
// Revision: 
// Revision 0.01 - File Created
// Additional Comments: 
//
//////////////////////////////////////////////////////////////////////////////////
module uart(clk, RxD, TxD, RxD_data_ready, TxD_start, GPout, GPin);
    input clk;
    input RxD;
    output TxD;
    output RxD_data_ready;
    input TxD_start;
    output [7:0] GPout;
    input [7:0] GPin;
    
    ///////////////////////////////////////////////////
    wire RxD_data_ready;
    wire [7:0] RxD_data;
    async_receiver deserializer(.clk(clk), .RxD(RxD), .RxD_data_ready(RxD_data_ready), .RxD_data(RxD_data));
    
    reg [7:0] GPout;
    always @(posedge clk) if(RxD_data_ready) GPout <= RxD_data;

    initial begin
        GPout = 8'h00;
    end
    
    ///////////////////////////////////////////////////
    async_transmitter serializer(.clk(clk), .TxD(TxD), .TxD_start(TxD_start), .TxD_data(GPin));

endmodule
