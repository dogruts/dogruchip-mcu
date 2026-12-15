module sync_fifo #(
    parameter WIDTH = 8,
    parameter DEPTH = 16
)(
    input logic clk,
    input logic rst_n,
    input logic[WIDTH-1:0] din,
    input logic rden, wren,
    output logic fifo_empty,
    output logic fifo_full,
    output logic[WIDTH-1:0] dout
);
    localparam  PTRBITS = $clog2(DEPTH);
    localparam  CNTBITS = PTRBITS+1;

    logic[CNTBITS-1:0] count;
    logic[PTRBITS-1:0] rptr, wptr;
    logic[WIDTH-1:0] mem[0:DEPTH-1];

    assign fifo_empty = rptr == wptr;
    assign fifo_full = count == CNTBITS'(DEPTH);
    assign dout = mem[rptr];

    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            count <= '0;
            rptr <= '0;
            wptr <= '0;
        end
        else begin
            if(wren && !fifo_full) begin
                mem[wptr] <= din;
                count <= count + 1;
                wptr <= (wptr == DEPTH-1) ? '0 : wptr+1;
            end
            if(rden && !fifo_empty) begin
                count <= count - 1;
                rptr <= (rptr == DEPTH-1) ? '0 : rptr+1;
            end
        end
    end
endmodule