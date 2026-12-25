`timescale 1ps/1ps

module uart_tb;

    reg clk;
    reg rst;
    reg wr_enb;
    reg rdy_clr;
    reg [7:0] data_in;

    wire tx;
    wire rx;
    wire busy;
    wire rdy;
    wire [7:0] data_out;

    // Loopback connection
    assign rx = tx;

    // Device Under Test
    uart_top #(
        .CLK_FREQ(50_000_000),
        .BAUD_RATE(9600),
        .OVERSAMPLE(16)
    ) dut (
        .clk(clk),
        .rst(rst),
        .wr_enb(wr_enb),
        .data_in(data_in),
        .tx(tx),
        .busy(busy),
        .rx(rx),
        .rdy_clr(rdy_clr),
        .rdy(rdy),
        .data_out(data_out)
    );

    // Generate 50 MHz clock
    initial clk = 0;

    always #10000 clk = ~clk;

    // Task to transmit and verify a byte
    task send_data;
        input [7:0] value;

        begin
            wait(busy == 0);

            @(negedge clk);
            data_in = value;
            wr_enb = 1;

            @(negedge clk);
            wr_enb = 0;

            // Wait until receiver receives data
            wait(rdy == 1);

            if (data_out === value)
                $display("PASS: Sent = %h, Received = %h",
                         value, data_out);
            else
                $display("FAIL: Sent = %h, Received = %h",
                         value, data_out);

            // Clear receiver ready signal
            @(negedge clk);
            rdy_clr = 1;

            @(negedge clk);
            rdy_clr = 0;

            wait(busy == 0);
        end
    endtask

    initial
    begin
        // Generate waveform file
        $dumpfile("uart.vcd");
        $dumpvars(1, uart_tb);

        // Initialize signals
        rst = 1;
        wr_enb = 0;
        rdy_clr = 0;
        data_in = 0;

        // Reset the UART
        repeat(5) @(negedge clk);
        rst = 0;

        // Test different data patterns
        send_data(8'hA5);
        send_data(8'h55);
        send_data(8'hAA);
        send_data(8'hFF);
        send_data(8'h00);
        send_data(8'h42);

        $display("All test cases completed.");

        repeat(10) @(negedge clk);

        $finish;
    end

    // Timeout protection
    initial
    begin
        #20_000_000_000;
        $display("ERROR: Simulation timeout.");
        $finish;
    end

endmodule