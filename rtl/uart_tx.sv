module uart_tx #(
    parameter WIDTH = 8
) (
    input logic clk,
    input logic rst_n,
    input logic[WIDTH-1:0] din,
    input logic tx_start,
    input logic baud_tick,
    input logic baud_half_tick,
    input logic[1:0] uart_stp,
    output logic dout,
    output logic tx_busy,
    output logic fifo_rden,
    output logic tx_clear,
    output logic tx_done
);
    localparam CNTBITS = $clog2(WIDTH) + 1;
    logic[WIDTH-1:0] sh;
    logic[CNTBITS-1:0] cnt;
    logic prev_tick;
    logic stop_tick;

    typedef enum {
        IDLE,
        START,
        DATA,
        STOP
    }fsm;

    fsm state; 
    
    always_comb begin
        if(uart_stp == 2'b00) stop_tick = baud_tick;
        else if(uart_stp == 2'b01) stop_tick = baud_half_tick && prev_tick;
        else stop_tick = baud_tick && prev_tick;
    end

    always_ff @( posedge clk or negedge rst_n ) begin
        if(!rst_n) begin
            tx_busy <= 0;
            fifo_rden <= 0;
            dout <= 1;
            cnt <= '0;
            state <= IDLE;
            prev_tick <= 0;
        end
        else begin
            fifo_rden <= 0;
            tx_clear <= 0;
            tx_done <= 0;
            case (state)
                IDLE:  begin fifo_rden <= 1; sh <= din;
                    cnt <= '0; 
                    tx_busy <= 0;
                    if(tx_start) begin  tx_busy <= 1; tx_clear <= 1; state <= START; end
                end
                START: begin
                    dout <= 0;
                    if(baud_tick) begin
                        state <= DATA;    
                    end
                end
                DATA: begin if(baud_tick) begin
                    dout <= sh[0];
                    if(cnt != WIDTH-1) begin
                        cnt <= cnt + 1;
                        sh <= sh >> 1;
                    end
                    else begin
                        cnt <= '0;
                        state <= STOP;
                    end
                end 
            end
                STOP: begin if(baud_tick) begin
                     if(!prev_tick) begin 
                        prev_tick<=1;
                     end
                end
                    if(stop_tick) begin
                        dout <= 1; tx_done <= 1; prev_tick <= 0;  state <= IDLE; 
                    end
                  end
                default: state <= IDLE;
            endcase
        end
    end
endmodule