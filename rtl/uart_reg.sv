module uart_reg #(
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32
)(
    input logic clk,
    input logic rst_n,
    input logic[ADDR_WIDTH-1:0] waddr,
    input logic[DATA_WIDTH-1:0] wdata,
    input logic[ADDR_WIDTH-1:0] raddr,
    input logic wen, ren,
    input logic[7:0] rx,
    input logic tx_busy, rx_busy,
    input logic tx_full, tx_done, rx_done,
    input logic rx_empty, rx_full, tx_empty,
    output logic[DATA_WIDTH-1:0] rdata,
    output logic rderr,
    output logic wrerr,
    output logic[DATA_WIDTH-1:0] clocks_per_bit,
    output logic[7:0] tx,
    output logic[1:0] stop,
    output logic[2:0] confg,
    output logic[1:0] ovs,
    output logic[5:0] irq_clear,
    output logic[5:0] irq_enable,
    output logic tx_fifo_wren,
    output logic rx_fifo_rden
);

    localparam int CPB = 6'h00; //clocks-per-bit
    localparam int STP = 6'h04; //stop
    localparam int RDR = 6'h08; //rx
    localparam int TDR = 6'h0C; //tx
    localparam int CFG = 6'h10; //config
    localparam int OVS = 6'h14; //oversampling
    localparam int STT = 6'h18; //status
    localparam int IRQC = 6'h1C; //irq clear
    localparam int IRQE = 6'h20; //irq enable




    logic[7:0] uart_rdr, uart_tdr;
    logic[31:0] uart_cpb;
    logic[1:0] uart_stp;
    logic[2:0] uart_cfg;
    logic[5:0] r_offset, w_offset;
    logic[2:0] uart_ovs;
    logic[5:0] uart_irq_enable;
    logic[5:0] uart_irq_clear;
    logic[31:0] uart_status;
  

    assign r_offset = raddr[5:0];
    assign w_offset = waddr[5:0];

    always_comb begin
        uart_status = '0;
        uart_status = {rx_empty, rx_full, rx_busy, tx_empty, tx_full, tx_busy};
    end
    assign busy = rx_busy || tx_busy;
    //assign wrerr = (wen && busy) && w_offset != TDR;


    always_ff @(posedge clk or negedge rst_n) begin
        if(!rst_n) begin
            uart_cpb <= 32'd5000;
            uart_stp <= 2'b00;
            uart_rdr <= '0;
            uart_tdr <= '0;
            uart_cfg <= '0;
            uart_ovs <= 2'b10;
            uart_irq_enable <= 6'b1_1_1_1_1_1;
            uart_irq_clear <= '0;
            rderr <= 0;
            wrerr <= 0;
            tx_fifo_wren <= 0;
            rx_fifo_rden <= 0;
        end
        else begin
            wrerr <= 0;
            rderr <= 0;
            
            tx_fifo_wren <= 0;
            rx_fifo_rden <= 0;
            if(wen) begin
                case(w_offset)
                    CPB: begin if(!busy) begin
                            if(wdata >= 2) uart_cpb <= wdata;
                            else wrerr <= 1;
                        end
                    end
                    STP: if(!busy) uart_stp <= wdata[1:0]; else wrerr <= 1;
                    RDR: wrerr <= 1;
                    TDR: if(!tx_full) 
                    begin
                         tx_fifo_wren <= 1; 
                         uart_tdr <= wdata[7:0]; 
                         tx <= uart_tdr; 
                    end 
                        else wrerr <= 1;
                    CFG: if(!busy) uart_cfg <= wdata[2:1]; else wrerr <= 1;
                    OVS: if(!busy) uart_ovs <= wdata[1:0]; else wrerr <= 1;
                    STT: wrerr <= 1;
                    IRQC: uart_irq_clear <= wdata[5:0];
                    IRQE: uart_irq_enable <= wdata[5:0];
                    default: wrerr <= 1;
                endcase
            end
            if(ren) begin
                rderr <= 0;
                case(r_offset)
                    CPB: rdata <= uart_cpb;
                    STP: rdata <= {30'd0, uart_stp};
                    RDR: if(!rx_empty)
                     begin 
                        rx_fifo_rden <= 1; 
                        uart_rdr <= rx;
                         rdata <= {24'd0, uart_rdr};
                         end
                          else rderr <= 1 ;
                    TDR: rdata <= {24'd0, uart_tdr};
                    STT: rdata <= uart_status;
                    CFG: rdata <= {29'd0, uart_cfg};
                    OVS: rdata <= {30'd0, uart_ovs};
                    default: rderr <= 1;
                endcase
            end
            if(rx_done) uart_cfg[1] <= 1'b1;
            if(tx_done) begin
                 uart_cfg[0] <= 0; 
                 uart_cfg[2] <= 1'b1;
            end
            clocks_per_bit <= uart_cpb;
            stop <= uart_stp;
            confg <= uart_cfg;
            ovs <= uart_ovs;    
            irq_enable <= uart_irq_enable;
            irq_clear <= uart_irq_clear;
        end
    end
endmodule