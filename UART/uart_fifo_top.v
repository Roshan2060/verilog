// uart_fifo_top.v
// Integrates TX and RX FIFOs with the existing UART core.
// Uses 8N1 configuration and 16x RX oversampling.
// Simulation verification is pending.

`timescale 1ps/1ps

module uart_fifo_top #(
    parameter CLK_FREQ   = 50_000_000,
    parameter BAUD_RATE  = 9600,
    parameter FIFO_DEPTH = 16
)(
    input clk,
    input rst,

    // Transmitter interface
    input wr_enb,
    input [7:0] data_in,
    output tx,
    output tx_full,

    // Receiver interface
    input rx,
    input rd_enb,
    output [7:0] data_out,
    output rx_empty,
    output rx_full,

    // Status signals
    output tx_busy,
    output reg rx_overrun
);

    // Internal TX signals
    wire [7:0] tx_fifo_data;
    wire tx_empty;
    wire tx_start;

    // Internal RX signals
    wire [7:0] rx_uart_data;
    wire rx_rdy;
    wire rx_rdy_clr;
    wire rx_write;

    // Start transmission when UART is idle
    // and TX FIFO contains data
    assign tx_start = !tx_busy && !tx_empty;

    // Accept received data when RX FIFO has space
    // or a simultaneous read frees a slot
    assign rx_write = rx_rdy &&
                     (!rx_full || rd_enb);

    // Acknowledge received byte
    assign rx_rdy_clr = rx_rdy;


    // Transmitter FIFO
    fifo #(
        .DATA_WIDTH(8),
        .DEPTH(FIFO_DEPTH)
    ) tx_fifo (
        .clk(clk),
        .rst(rst),
        .wr_enb(wr_enb && !tx_full),
        .rd_enb(tx_start),
        .data_in(data_in),
        .data_out(tx_fifo_data),
        .full(tx_full),
        .empty(tx_empty),
        .count()
    );


    // Receiver FIFO
    fifo #(
        .DATA_WIDTH(8),
        .DEPTH(FIFO_DEPTH)
    ) rx_fifo (
        .clk(clk),
        .rst(rst),
        .wr_enb(rx_write),
        .rd_enb(rd_enb && !rx_empty),
        .data_in(rx_uart_data),
        .data_out(data_out),
        .full(rx_full),
        .empty(rx_empty),
        .count()
    );


    // Existing UART core
    uart_top #(
        .CLK_FREQ(CLK_FREQ),
        .BAUD_RATE(BAUD_RATE),
        .OVERSAMPLE(16)
    ) uart_core (
        .clk(clk),
        .rst(rst),

        // Transmitter
        .wr_enb(tx_start),
        .data_in(tx_fifo_data),
        .tx(tx),
        .busy(tx_busy),

        // Receiver
        .rx(rx),
        .rdy_clr(rx_rdy_clr),
        .rdy(rx_rdy),
        .data_out(rx_uart_data)
    );


    // Receiver overrun detection
    // Incoming byte is discarded if RX FIFO is full.
    // Overrun flag remains high until reset.
    always @(posedge clk)
    begin
        if (rst)
            rx_overrun <= 1'b0;

        else if (rx_rdy && rx_full && !rd_enb)
            rx_overrun <= 1'b1;
    end

endmodule