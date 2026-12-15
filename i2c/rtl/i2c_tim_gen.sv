  typedef enum logic[2:0]{
        TIMING_IDLE,
        TIMING_START,
        TIMING_DATA,
        TIMING_STOP,
        TIMING_BUSFREE
    }tmode;


module i2c_tim_gen #(
    parameter int unsigned CLK_FREQ_HZ = 50_000_000,
    parameter int unsigned I2C_FREQ_HZ = 400_000
) (
    input logic clk,
    input logic rst_n,
    input logic scl_in,
    input logic start,stop,
    input tmode timing_mode,
    output logic phase,
    output logic data_tick,
    output logic start_tick,
    output logic stop_tick,
    output logic bus_free_tick
);
    localparam int unsigned TOTAL_CYCLES = CLK_FREQ_HZ/I2C_FREQ_HZ;
    localparam int unsigned LOW_CYCLES = TOTAL_CYCLES * 0.6;
    localparam int unsigned HIGH_CYCLES = TOTAL_CYCLES * 0.4;
    localparam int unsigned CLK_FREQ_MHZ = CLK_FREQ_HZ / 1_000_000;
    localparam int unsigned START_STOP_CYCLES = CLK_FREQ_MHZ * 0.6;
    localparam int unsigned BUS_FREE_CYCLES = CLK_FREQ_MHZ * 1.3;

    logic[7:0] cnt;
    logic running;

  

    tmode timing;

    always_ff @( posedge clk or negedge rst_n ) begin
        if(!rst_n) begin
            phase <= 1;
            data_tick <= 0;
            start_tick <= 0;
            stop_tick <= 0;
            bus_free_tick <= 0;
            cnt <= '0;
            running <= 0;
        end
        else begin
            data_tick <= 0;
            start_tick <= 0;
            stop_tick <= 0;
            bus_free_tick <= 0;
            if(start) begin
                running <= 1;
                phase <= 0;
            end
            else if(stop) begin 
                running <= 0;
            end

            if(running) begin

                if(timing_mode == TIMING_DATA) begin
                if(!phase) begin
                    if(cnt == LOW_CYCLES) begin
                        phase <= 1;
                        data_tick <= 1;
                        cnt <= '0;
                    end
                    else cnt <= cnt + 1;
                end
                else begin
                    if(scl_in != 0) begin
                    if(cnt == HIGH_CYCLES) begin
                        phase <= 0;
                        data_tick <= 1;
                        cnt <= '0;
                    end
                    else cnt <= cnt + 1;
                        end
                    end
                end
                if(timing_mode == TIMING_START) begin
                    if(cnt == START_STOP_CYCLES) begin
                        phase <= 1;
                        start_tick <= 1;
                        cnt <= '0;
                    end
                    else cnt <= cnt + 1;
                end
                if(timing_mode == TIMING_STOP) begin
                    if(cnt == START_STOP_CYCLES) begin
                        phase <= 1;
                        stop_tick <= 1;
                        cnt <= '0;
                    end
                    else cnt <= cnt + 1;
                end
                if(timing_mode == TIMING_BUSFREE) begin
                    //todo
                end
        end

        end
    end

endmodule