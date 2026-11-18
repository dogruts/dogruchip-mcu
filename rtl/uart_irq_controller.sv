module uart_irq_controller(
    input logic clk,
    input logic rst_n,
    input logic timeout,
    input logic tx_done,
    input logic tx_empty,
    input logic rx_frame_err,
    input logic rx_overflow,
    input logic tx_full,
    input logic[5:0] uart_irq_clear,
    input logic[5:0] uart_irq_enable,
    output logic uart_irq
);
    logic[5:0] uart_irq_pending;
    logic[5:0] irq_events;
    assign irq_events = {tx_full, rx_overflow, rx_frame_err, tx_empty, tx_done, timeout};
    assign uart_irq = |(uart_irq_pending & uart_irq_enable);

    always_ff @( posedge clk or negedge rst_n ) begin
        if(!rst_n) begin
            uart_irq_pending <= '0;
        end
        else begin
            uart_irq_pending <= (uart_irq_pending & ~uart_irq_clear) | irq_events;
        end
    end

endmodule