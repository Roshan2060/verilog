`timescale 1ps/1ps

module BudrateGenerator #(
    parameter CLK_FREQ   = 50_000_000,
    parameter BAUD_RATE  = 9600,
    parameter OVERSAMPLE = 16
)(
    input clk,
    input rst,
    output rx_enb,
    output tx_enb
);

    localparam TX_DIV =
        (CLK_FREQ + BAUD_RATE/2) / BAUD_RATE;

    localparam RX_FREQ = BAUD_RATE * OVERSAMPLE;

    localparam RX_DIV =
        (CLK_FREQ + RX_FREQ/2) / RX_FREQ;

    reg [$clog2(TX_DIV)-1:0] tx_counter;
    reg [$clog2(RX_DIV)-1:0] rx_counter;

    always @(posedge clk)
    begin
        if (rst)
            tx_counter <= 0;
        else if (tx_counter == TX_DIV - 1)
            tx_counter <= 0;
        else
            tx_counter <= tx_counter + 1'b1;
    end

    always @(posedge clk)
    begin
        if (rst)
            rx_counter <= 0;
        else if (rx_counter == RX_DIV - 1)
            rx_counter <= 0;
        else
            rx_counter <= rx_counter + 1'b1;
    end

    assign tx_enb = (tx_counter == TX_DIV - 1) && !rst;
    assign rx_enb = (rx_counter == RX_DIV - 1) && !rst;

endmodule