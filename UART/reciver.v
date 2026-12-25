`timescale 1ps/1ps

module uart_reciver (
    input clk,
    input rst,
    input rx,
    input rdy_clr,
    input clk_enb,
    output reg rdy,
    output reg [7:0] data_out
);

    localparam start_state    = 2'b00;
    localparam data_out_state = 2'b01;
    localparam stop_state     = 2'b10;

    reg [1:0] state;
    reg [3:0] sample;
    reg [2:0] index;
    reg [7:0] temp_register;

    reg receiving;

    // Synchronize asynchronous RX input
    reg rx_meta;
    reg rx_sync;

    always @(posedge clk)
    begin
        if (rst)
        begin
            rx_meta <= 1'b1;
            rx_sync <= 1'b1;
        end
        else
        begin
            rx_meta <= rx;
            rx_sync <= rx_meta;
        end
    end

    // UART receiver FSM
    always @(posedge clk)
    begin
        if (rst)
        begin
            state         <= start_state;
            sample        <= 0;
            index         <= 0;
            temp_register <= 0;
            data_out      <= 0;
            rdy           <= 0;
            receiving     <= 0;
        end

        else
        begin

            if (rdy_clr)
                rdy <= 1'b0;

            if (clk_enb)
            begin
                case (state)

                    // START STATE
                    start_state:
                    begin
                        if (!receiving)
                        begin
                            if (rx_sync == 1'b0)
                            begin
                                receiving <= 1'b1;
                                sample <= 0;
                            end
                        end

                        else
                        begin
                            sample <= sample + 1'b1;

                            // Validate start bit at midpoint
                            if (sample == 4'd7 &&
                                rx_sync == 1'b1)
                            begin
                                receiving <= 1'b0;
                                sample <= 0;
                            end

                            // Start bit completed
                            else if (sample == 4'd15)
                            begin
                                state <= data_out_state;
                                sample <= 0;
                                index <= 0;
                                temp_register <= 0;
                            end
                        end
                    end

                    // DATA STATE
                    data_out_state:
                    begin
                        sample <= sample + 1'b1;

                        // Sample at midpoint
                        if (sample == 4'd7)
                        begin
                            temp_register[index] <= rx_sync;
                        end

                        // Complete one bit period
                        if (sample == 4'd15)
                        begin
                            sample <= 0;

                            if (index == 3'd7)
                                state <= stop_state;
                            else
                                index <= index + 1'b1;
                        end
                    end

                    // STOP STATE
                    stop_state:
                    begin
                        sample <= sample + 1'b1;

                        // Validate stop bit
                        if (sample == 4'd7)
                        begin
                            if (rx_sync == 1'b1)
                            begin
                                data_out <= temp_register;
                                rdy <= 1'b1;
                            end
                        end

                        // Complete reception
                        if (sample == 4'd15)
                        begin
                            state <= start_state;
                            sample <= 0;
                            receiving <= 1'b0;
                        end
                    end

                    default:
                    begin
                        state <= start_state;
                        sample <= 0;
                        index <= 0;
                        receiving <= 1'b0;
                    end

                endcase
            end
        end
    end

endmodule