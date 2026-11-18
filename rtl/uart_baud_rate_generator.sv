module uart_baud_rate_generator #(

)(
    input logic clk,
    input logic rst_n,
    input logic[31:0] cpb,
    input logic[1:0] ovs,
    input logic tx_clear,
    input logic rx_clear,
    output logic rx_tick,
    output logic tx_tick,
    output logic tx_half_tick,
    output logic[4:0] oversample
);

    
    //logic[31:0] rx_reg_cpb;
    logic[31:0] rx_count, tx_count;


    assign tx_tick = tx_count == cpb-1;
    assign rx_tick = rx_count == (cpb >> oversample) - 1;
    assign tx_half_tick = tx_count == (cpb>>1);


    always_comb begin
        case (ovs)
            2'b00: oversample = 5'd4;
            2'b01: oversample = 5'd8;
            2'b10: oversample = 5'd16;
            default: oversample = 5'd16;
        endcase
    end

    always_ff @(posedge clk or negedge rst_n ) begin
        if(!rst_n) begin
            rx_count <= '0;
            tx_count <= '0;
        end
        else begin
            if(rx_count == (cpb >> oversample)-1 && !rx_clear) begin
                rx_count <= '0;
            end
            else begin 
                if(rx_clear) rx_count <= '0; 
                else rx_count <= rx_count + 1;
             end
            if(tx_count == cpb && !tx_clear) begin
                tx_count <= '0;
            end
            else begin 
                if(tx_clear) tx_count <= '0;
                else tx_count <= tx_count + 1; 
            end
        end
    end

endmodule