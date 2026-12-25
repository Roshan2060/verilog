`timescale 1ps/1ps

module uart_top #(
    parameter CLK_FREQ   = 50_000_000,
    parameter BAUD_RATE  = 9600,
    parameter OVERSAMPLE = 16
)(
    input clk,
    input rst,

    // Transmitter interface
    input wr_enb,
    input [7:0] data_in,
    output tx,
    output busy,

    // Receiver interface
    input rx,
    input rdy_clr,
    output rdy,
    output [7:0] data_out
);

    // Internal enable signals
    wire tx_enb;
    wire rx_enb;


    // Baud Rate Generator
    BudrateGenerator #(
        .CLK_FREQ(CLK_FREQ),
        .BAUD_RATE(BAUD_RATE),
        .OVERSAMPLE(OVERSAMPLE)
    ) baud_generator (
        .clk(clk),
        .rst(rst),
        .rx_enb(rx_enb),
        .tx_enb(tx_enb)
    );


    // UART Transmitter
    Transmitter transmitter (
        .clk(clk),
        .rst(rst),
        .wr_enb(wr_enb),
        .tx_enb(tx_enb),
        .data_in(data_in),
        .tx(tx),
        .busy(busy)
    );


    // UART Receiver
    uart_reciver receiver (
        .clk(clk),
        .rst(rst),
        .rx(rx),
        .rdy_clr(rdy_clr),
        .clk_enb(rx_enb),
        .rdy(rdy),
        .data_out(data_out)
    );

endmodule