`timescale 1ps/1ps

module fifo #(
    parameter DATA_WIDTH = 8,
    parameter DEPTH = 16
)(
    input clk,
    input rst,
    input wr_enb,
    input rd_enb,
    input [DATA_WIDTH-1:0] data_in,
    output [DATA_WIDTH-1:0] data_out,
    output full,
    output empty,
    output reg [$clog2(DEPTH+1)-1:0] count
);

    // DEPTH must be >= 1.
    localparam PTR_WIDTH = (DEPTH > 1) ? $clog2(DEPTH) : 1;

    reg [DATA_WIDTH-1:0] memory [0:DEPTH-1];
    reg [PTR_WIDTH-1:0] wr_ptr;
    reg [PTR_WIDTH-1:0] rd_ptr;

    wire write_valid;
    wire read_valid;

    assign full  = (count == DEPTH);
    assign empty = (count == 0);

    // First-word fall-through: head is available before a read.
    // The output is only valid when empty == 0.
    assign data_out = empty ? {DATA_WIDTH{1'b0}} : memory[rd_ptr];

    // A read frees a slot even when the FIFO is full.
    // An empty FIFO does not consume data until it has been stored.
    assign read_valid  = rd_enb && !empty;
    assign write_valid = wr_enb && (!full || read_valid);

    always @(posedge clk)
    begin
        if (rst)
        begin
            wr_ptr <= 0;
            rd_ptr <= 0;
            count  <= 0;
        end
        else
        begin
            if (write_valid)
            begin
                memory[wr_ptr] <= data_in;
                if (wr_ptr == DEPTH-1)
                    wr_ptr <= 0;
                else
                    wr_ptr <= wr_ptr + 1'b1;
            end

            if (read_valid)
            begin
                if (rd_ptr == DEPTH-1)
                    rd_ptr <= 0;
                else
                    rd_ptr <= rd_ptr + 1'b1;
            end

            case ({write_valid, read_valid})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
                default: count <= count;
            endcase
        end
    end

endmodule
