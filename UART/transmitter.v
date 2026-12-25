`timescale 1ps/1ps

module Transmitter (
    input clk,
    input wr_enb,
    input rst,
    input tx_enb,
    input [7:0] data_in,
    output reg tx,
    output busy
);

    localparam idle_state  = 2'b00;
    localparam start_state = 2'b01;
    localparam data_state  = 2'b10;
    localparam stop_state  = 2'b11;

    reg [7:0] data;
    reg [2:0] index;
    reg [1:0] state;
    reg stop_sent;

    always @(posedge clk)
    begin
        if (rst)
        begin
            tx        <= 1'b1;
            state     <= idle_state;
            data      <= 8'b0;
            index     <= 3'b0;
            stop_sent <= 1'b0;
        end

        else
        begin
            case (state)

                // IDLE STATE
                idle_state:
                begin
                    tx <= 1'b1;

                    if (wr_enb)
                    begin
                        data  <= data_in;
                        index <= 3'b0;
                        state <= start_state;
                    end
                end

                // START STATE
                start_state:
                begin
                    if (tx_enb)
                    begin
                        tx    <= 1'b0;
                        state <= data_state;
                    end
                end

                // DATA STATE
                data_state:
                begin
                    if (tx_enb)
                    begin
                        tx <= data[index];

                        if (index == 3'd7)
                        begin
                            state     <= stop_state;
                            stop_sent <= 1'b0;
                        end
                        else
                            index <= index + 1'b1;
                    end
                end

                // STOP STATE
                stop_state:
                begin
                    if (tx_enb)
                    begin
                        if (!stop_sent)
                        begin
                            tx        <= 1'b1;
                            stop_sent <= 1'b1;
                        end
                        else
                        begin
                            state     <= idle_state;
                            stop_sent <= 1'b0;
                        end
                    end
                end

                // DEFAULT STATE
                default:
                begin
                    tx        <= 1'b1;
                    state     <= idle_state;
                    stop_sent <= 1'b0;
                end

            endcase
        end
    end

    assign busy = (state != idle_state);

endmodule