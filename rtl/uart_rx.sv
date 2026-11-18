module uart_rx #(
    parameter WIDTH = 8
) (
    input logic clk,
    input logic rst_n,
    input logic din,
    input logic baud_tick,
    input logic rx_full,
    input logic[4:0] oversample,
    output logic[WIDTH-1:0] dout,
    output logic fifo_wren,
    output logic rx_busy,
    output logic rx_clear,
    output logic rx_overflow,
    output logic rx_frame_err,
    output logic rx_done
);
    localparam CNTBITS = $clog2(WIDTH) + 1;

    logic[WIDTH-1:0] sh;
    logic[CNTBITS-1:0] cnt;
    logic[4:0] s_cnt;
    logic s0,s1,s2;
    logic sampled;
    logic svalid;
    logic tick_valid; 

    typedef enum { 
        IDLE,
        START,
        DATA,
        STOP
    } fsm;

    fsm state;

    assign sampled = (s0 & s1) | (s1 & s2) | (s0 & s2);

    always_ff @( posedge clk or negedge rst_n ) begin
        if(!rst_n) begin
            cnt <= '0;
            rx_busy <= 0;
            fifo_wren <= 0;
            state <= IDLE;
            s_cnt <= '0;
            svalid <= 0;
            rx_clear <= 0;
            sh <= '0;
            s0 <= 0;
            s1 <= 0;
            s2 <= 0;
            dout <= '0;
            rx_overflow <= 0;
            rx_frame_err <= 0;
            rx_done <= 0;
        end
        else begin
            svalid <= 0;
            fifo_wren <= 0;
            rx_overflow <= 0;
            rx_frame_err <= 0;
            rx_done <= 1;
            if(baud_tick) begin
                if(s_cnt == oversample - 1) begin s_cnt <= '0; end  
                else begin s_cnt <= s_cnt + 1; 
                if(s_cnt == (oversample >> 1) - 1) s0 <= din;
                if(s_cnt == (oversample >> 1)) s1 <= din;
                if(s_cnt == (oversample >> 1) + 1) begin s2 <= din; svalid <= 1; end
                end
            end 
            case (state)
                IDLE: begin
                    cnt <= '0;
                    rx_busy <= 0;
                    if(!din) begin  rx_busy <= 1; s_cnt <= '0; rx_clear <= 1; state <=START; end
                        else state <= IDLE;
                end
                START: begin
                    rx_clear <= 0;
                    if(svalid) begin
                        if(!sampled) state <= DATA;
                        else state <=IDLE;
                    end
                end
                DATA: begin
                    if(svalid) begin
                        if(cnt == WIDTH-1) state <= STOP;
                        else begin 
                        cnt <= cnt + 1;
                        end
                        sh[cnt] <= sampled;
                    end
                    else state <= DATA;
                end
                STOP: begin
                    if(svalid) begin
                        if(sampled) begin
                            if(!rx_full) begin
                            fifo_wren <= 1;
                            dout <= sh;
                            end
                            else rx_overflow <= 1;
                            rx_done <= 1;
                        end
                        else rx_frame_err <= 1;
                        state <= IDLE;
                    end
                    
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule