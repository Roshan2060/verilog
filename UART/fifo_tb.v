`timescale 1ps/1ps

module fifo_tb;

    localparam DEPTH = 3; // Non-power-of-two depth tests pointer wrap.
    reg clk = 0;
    reg rst = 1;
    reg wr_enb = 0;
    reg rd_enb = 0;
    reg [7:0] data_in = 0;
    wire [7:0] data_out;
    wire full;
    wire empty;
    wire [$clog2(DEPTH+1)-1:0] count;

    fifo #(.DATA_WIDTH(8), .DEPTH(DEPTH)) dut (
        .clk(clk), .rst(rst),
        .wr_enb(wr_enb), .rd_enb(rd_enb),
        .data_in(data_in), .data_out(data_out),
        .full(full), .empty(empty), .count(count)
    );

    always #10000 clk = ~clk; // 50 MHz

    task step;
        input wr;
        input rd;
        input [7:0] value;
        input integer expected_count;
        input [7:0] expected_head;
        begin
            @(negedge clk);
            wr_enb = wr;
            rd_enb = rd;
            data_in = value;
            @(posedge clk);
            #1; // Wait for nonblocking assignments.
            if (count !== expected_count ||
                full !== (expected_count == DEPTH) ||
                empty !== (expected_count == 0))
                $fatal(1, "FAIL: count/flags; expected %0d, got %0d",
                       expected_count, count);
            if (expected_count != 0 && data_out !== expected_head)
                $fatal(1, "FAIL: expected head %h, got %h",
                       expected_head, data_out);
        end
    endtask

    initial
    begin
        $dumpfile("fifo.vcd");
        $dumpvars(1, fifo_tb);

        repeat (3) @(negedge clk);
        rst = 0;

        step(0, 1, 8'h00, 0, 8'h00); // Underflow blocked.
        step(1, 0, 8'hA5, 1, 8'hA5);
        step(1, 0, 8'h55, 2, 8'hA5);
        step(1, 0, 8'hAA, 3, 8'hA5);
        step(1, 0, 8'hFF, 3, 8'hA5); // Overflow blocked.

        step(1, 1, 8'h42, 3, 8'h55); // Full: read and write.
        step(0, 1, 8'h00, 2, 8'hAA);
        step(1, 1, 8'h10, 2, 8'h42); // Simultaneous read/write.
        step(0, 1, 8'h00, 1, 8'h10);
        step(0, 1, 8'h00, 0, 8'h00);

        // Empty: write accepted, read ignored.
        step(1, 1, 8'h77, 1, 8'h77);
        step(0, 1, 8'h00, 0, 8'h00);

        step(1, 0, 8'h99, 1, 8'h99);
        @(negedge clk);
        rst = 1;
        wr_enb = 0;
        rd_enb = 0;
        @(posedge clk);
        #1;
        if (count !== 0 || empty !== 1'b1 || full !== 1'b0)
            $fatal(1, "FAIL: reset did not clear FIFO");

        $display("PASS: All FIFO tests completed.");
        $finish;
    end

    initial
    begin
        #10_000_000;
        $fatal(1, "FAIL: simulation timeout");
    end

endmodule
