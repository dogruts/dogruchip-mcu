module i2c_pin #(

) (
    input logic clk,
    input logic rst_n,
    input logic data_tick,
    input logic start_tick,
    input logic stop_tick,
    input logic bus_free_tick,
    input logic phase,
    input logic sh_din,
    inout logic scl,
    inout logic sda,
    input logic[1:0] rw,
    input logic[1:0] start_stop,
    input logic[1:0] rx_nack_ack,
    input logic pin_write_en,
    output logic pin_busy,
    output logic bus_busy,
    output logic scl_out,
    output logic clk_start, clk_stop,
    output logic[2:0] timing_mode,
    output logic start_done, stop_done,
    output logic next_data,
    output logic sh_dout,
    output logic ack_done,
    output logic tx_nack_ack
);



    logic scl_down, sda_down;
    logic dout, din;
    logic[3:0] bit_cnt;

    typedef enum logic[2:0] {
        TIMING_IDLE,
        TIMING_START,
        TIMING_DATA,
        TIMING_STOP,
        TIMING_BUSFREE
    }tmode;

    tmode timing;


    typedef enum {
        IDLE,
        START,
        DATA,
        N_ACK,
        STOP
    }fsm;

    assign scl_out = scl;
    assign scl = scl_down ? 1'b0 : 1'bz;
    assign sda = sda_down ? 1'b0 : 1'bz;
    assign timing_mode = timing;

    fsm state;

    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            pin_busy <= 0;
            bus_busy <= 0;
            state <= IDLE;
            scl_down <= 0;
            sda_down <= 0;
            clk_start <= 0;
            clk_stop <= 0;
            timing <= TIMING_IDLE;
            next_data <= 0;
            bit_cnt <= '0;
            start_done <= 0;
            stop_done <= 0;
            ack_done <= 0;
        end
        else begin
            clk_start <= 0;
            clk_stop <= 0;
            next_data <= 0;
            start_done <= 0;
            stop_done <= 0;
            ack_done <= 0;

            if(pin_write_en) begin
                dout <= sh_din;
                pin_busy <= 1;
            end

            case(state)

            IDLE: begin
                if(start_stop <= 1) begin
                    state <= START;
                    pin_busy <= 1;
                end 
            end
            START: begin
                if(scl == 1) sda_down <= 1;
                clk_start <= 1;
                timing <= TIMING_START;
                if(start_tick) begin
                    start_done <= 1;
                    scl_down <= !phase;
                    bus_busy <= 1;
                    sda_down <= 0; 
                    state <= DATA; end
            end
            DATA: begin
                timing <= TIMING_DATA;
                if(data_tick) begin
                    scl_down <= !phase;
                    if(rw) begin //read
                        if(bit_cnt == 'd7) begin
                            state <= N_ACK;
                        end
                        else begin
                        din <= sda;
                        sh_dout <= din;
                        bit_cnt <= bit_cnt + 1;
                        end
                    end
                    else begin
                        if(bit_cnt == 'd7) state <= N_ACK;
                        else begin
                        sda_down <= dout;
                        next_data <= 1;
                        bit_cnt <= bit_cnt + 1;
                        end
                    end
                end 
            end
            N_ACK: begin
                timing <= TIMING_DATA;
                if(data_tick) begin
                    scl_down <= !data_tick;
                    if(rw) begin
                        sda_down <= rx_nack_ack;
                    end
                    else tx_nack_ack <= sda;
                    ack_done <= 1;
                    state <= STOP; 
                end
            end
            STOP: begin
                timing <= TIMING_STOP;
                if(scl == 1) begin 
                    sda_down <= 0;
                    scl_down <= 0;
                    if(stop_tick) begin
                        stop_done <= 1;
                        pin_busy <= 0;
                        bus_busy <= 0;
                        timing <= TIMING_BUSFREE;
                        if(bus_free_tick) state <= IDLE;
                    end
                 end
            end
            default: state <= IDLE;
            endcase
        end
    end


endmodule