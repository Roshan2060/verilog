// uart_fifo_tb.v
// Loopback testbench for UART with TX and RX FIFOs.
// Simulation verification is pending.

`timescale 1ps/1ps

module uart_fifo_tb;

    localparam FIFO_DEPTH = 8;

    reg clk;
    reg rst;
    reg wr_enb;
    reg rd_enb;
    reg [7:0] data_in;

    wire [7:0] data_out;
    wire tx;
    wire rx;
    wire tx_full;
    wire tx_busy;
    wire rx_empty;
    wire rx_full;
    wire rx_overrun;

    integer i;

    // Loopback connection
    assign rx = tx;

    // Device Under Test
    uart_fifo_top #(
        .CLK_FREQ(50_000_000),
        .BAUD_RATE(9600),
        .FIFO_DEPTH(FIFO_DEPTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .wr_enb(wr_enb),
        .data_in(data_in),
        .tx(tx),
        .tx_full(tx_full),
        .rx(rx),
        .rd_enb(rd_enb),
        .data_out(data_out),
        .rx_empty(rx_empty),
        .rx_full(rx_full),
        .tx_busy(tx_busy),
        .rx_overrun(rx_overrun)
    );


    // Generate 50 MHz clock
    initial clk = 0;

    always #10000 clk = ~clk;


    // Write data into TX FIFO
    task write_data;
        input [7:0] value;

        begin
            @(negedge clk);

            while (tx_full)
                @(negedge clk);

            data_in = value;
            wr_enb = 1'b1;

            @(negedge clk);
            wr_enb = 1'b0;

            $display("TX FIFO: Written = %h", value);
        end
    endtask


    // Read and verify data from RX FIFO
    task read_data;
        input [7:0] expected;

        begin
            @(negedge clk);

            while (rx_empty)
                @(negedge clk);

            if (data_out === expected)
                $display("PASS: Expected = %h, Received = %h",
                         expected, data_out);

            else
                $fatal(1, "FAIL: Expected = %h, Received = %h",
                       expected, data_out);

            rd_enb = 1'b1;

            @(negedge clk);
            rd_enb = 1'b0;
        end
    endtask


    initial
    begin

        $dumpfile("uart_fifo.vcd");
        $dumpvars(0, uart_fifo_tb);

        // Initialize signals
        rst = 1'b1;
        wr_enb = 1'b0;
        rd_enb = 1'b0;
        data_in = 8'b0;

        // Reset UART and FIFOs
        repeat(5) @(negedge clk);
        rst = 1'b0;


        // TEST 1: Multiple-byte transmission

        $display("\nTEST 1: Multiple-byte transmission");

        write_data(8'hA5);
        write_data(8'h55);
        write_data(8'hAA);
        write_data(8'hFF);
        write_data(8'h00);
        write_data(8'h42);

        read_data(8'hA5);
        read_data(8'h55);
        read_data(8'hAA);
        read_data(8'hFF);
        read_data(8'h00);
        read_data(8'h42);


        // TEST 2: RX FIFO empty condition

        $display("\nTEST 2: RX FIFO empty condition");

        if (rx_empty === 1'b1)
            $display("PASS: RX FIFO is empty");

        else
            $fatal(1, "FAIL: RX FIFO is not empty");

        if (rx_overrun !== 1'b0)
            $fatal(1, "FAIL: Unexpected receiver overrun");


        // TEST 3: RX FIFO full condition

        $display("\nTEST 3: RX FIFO full condition");

        for (i = 0; i < FIFO_DEPTH; i = i + 1)
        begin
            write_data(i[7:0]);
        end

        wait(rx_full == 1'b1);

        $display("PASS: RX FIFO is full");


        // TEST 4: Receiver overrun detection

        $display("\nTEST 4: Receiver overrun detection");

        write_data(8'hAB);

        wait(rx_overrun == 1'b1);

        $display("PASS: Receiver overrun detected");


        // TEST 5: Verify stored data was not overwritten

        $display("\nTEST 5: FIFO data integrity");

        for (i = 0; i < FIFO_DEPTH; i = i + 1)
        begin
            read_data(i[7:0]);
        end

        if (rx_empty !== 1'b1)
            $fatal(1, "FAIL: RX FIFO is not empty");


        // TEST 6: Reset overrun flag

        $display("\nTEST 6: Reset overrun flag");

        wait(tx_busy == 1'b0);

        @(negedge clk);
        rst = 1'b1;

        repeat(5) @(negedge clk);

        rst = 1'b0;

        if (rx_overrun === 1'b0)
            $display("PASS: Overrun flag cleared");

        else
            $fatal(1, "FAIL: Overrun flag not cleared");


        $display("\nAll UART FIFO test cases passed.");

        repeat(10) @(negedge clk);

        $finish;

    end


    // Simulation timeout protection
    initial
    begin

        #50_000_000_000;

        $fatal(1, "ERROR: Simulation timeout");

    end

endmodule