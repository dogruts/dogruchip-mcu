

module i2c_shift_register #(
    parameter WIDTH = 8
) (
    input logic clk,
    input logic rst_n,
    input logic[WIDTH-1:0] tx_din,
    input logic rx_din,
    input logic next_data,
    input logic pin_busy,
    input logic controller_busy,
    input rw_cmd read_write,
    output logic[WIDTH-1:0] rx_dout,
    output logic tx_dout,
    output logic rx_sh_busy, tx_sh_busy,
    output logic tx_done, rx_done,
    output logic pin_write_en
);
    localparam CNTBITS = $clog2(WIDTH) + 1; 

    logic[WIDTH-1:0] rx_sh, tx_sh;
    logic[CNTBITS-1:0] rx_cnt, tx_cnt;

    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            rx_dout <= '0;
            tx_dout <= 0;
            rx_sh_busy <= 0;
            tx_sh_busy <= 0;
            tx_done <= 0;
            rx_done <= 0;
            rx_sh <= '0;
            tx_sh <= '0;
            rx_cnt <= '0;
            tx_cnt <= 'd7;
            pin_write_en <= 0;
        end
        else begin
            rx_done <= 0;
            tx_done <= 0;
            pin_write_en <= 0;


            if(read_write == RW_READ) begin
                rx_sh_busy <= 1;
            if(rx_cnt == WIDTH-1) begin
                rx_dout <= rx_sh;
                rx_sh <= '0;
                rx_cnt <= '0;
                rx_sh_busy <= 0;
                rx_done <= 1;
            end
            else begin
                if(!pin_busy) begin
                rx_sh[rx_cnt] <= rx_din;
                rx_cnt <= rx_cnt + 1;
                end
            end
        end
        else if(read_write == RW_WRITE) begin
            tx_sh <= tx_din;
            tx_sh_busy <= 1;
            if(tx_cnt == 0) begin
                tx_sh_busy <= 0;
                tx_done <= 1;
            end
            else begin
                if(!pin_busy || next_data) begin
                pin_write_en <= 1;
                tx_dout <= tx_sh[tx_cnt];
                tx_cnt <= tx_cnt - 1;
                end
            end
        end
    end
end
//there can be problems with msb or lsb first im gonna fix
endmodule