module uart_rx_timeout#(
    parameter WIDTH = 8,
    parameter TIMEOUTBIT = 40 
) (
    input logic clk,
    input logic rst_n,
    input logic rx_busy,
    input logic rx_empty,
    input logic fifo_wren,
    input logic fifo_read,
    input logic timeout_tick,
    output logic timeout
);

    logic[5:0] tout_cnt;
    logic[5:0] prev;

    always_ff @( posedge clk or negedge rst_n ) begin
        if(!rst_n) begin
            tout_cnt <= '0;
            timeout <= 0;
        end
        else begin
            timeout <= 0;
            prev <= tout_cnt;
            if(rx_empty || fifo_wren || fifo_read || rx_busy) tout_cnt <= '0;
            else begin
                if(tout_cnt == TIMEOUTBIT) begin
                    if(prev != tout_cnt) timeout <= 1;
                end
                else if(timeout_tick) begin
                     tout_cnt <= tout_cnt + 1; end
            end
        end 
    end


endmodule