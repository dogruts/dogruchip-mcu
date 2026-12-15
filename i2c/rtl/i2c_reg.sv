module i2c_reg #(
    parameter DATA_WIDTH = 32,
    parameter ADDR_WIDTH = 32
)(
    input logic clk,
    input logic rst_n,
    input logic[ADDR_WIDTH-1:0] waddr,
    input logic[DATA_WIDTH-1:0] wdata,
    input logic[ADDR_WIDTH-1:0] raddr,
    input logic wen, ren,
    input logic[31:0] rx,
    input logic rx_done, tx_done,
    input logic controller_busy, bus_busy, pin_busy,
    output logic[DATA_WIDTH-1:0] rdata,
    output logic rderr, wrerr,
    output logic[2:0] nby,
    output logic[6:0] slv_adr,
    output logic[31:0] tx,
    output logic[3:0] confg
);

    localparam NBY = 'h00;
    localparam ADR = 'h04;
    localparam RDR = 'h08;
    localparam TDR = 'h0C;
    localparam CFG = 'h10;


    logic[2:0] i2c_nby;
    logic[6:0] i2c_adr;
    logic[31:0] i2c_rdr;
    logic[31:0] i2c_tdr;
    logic[3:0] i2c_cfg;
    logic[5:0] w_offset, r_offset;
    logic busy;

    assign r_offset = raddr[5:0];
    assign w_offset = waddr[5:0];

    assign busy = controller_busy || bus_busy;


    always_ff @( posedge clk or negedge rst_n ) begin
        if(!rst_n) begin
            i2c_nby <= 2'b11;
            i2c_adr <= '0;
            i2c_rdr <= '0;
            i2c_tdr <= '0;
            i2c_cfg <= '0;
            rderr <= 0;
            wrerr <= 0;
            tx <= '0;
        end
        else begin
            wrerr <= 0;
            rderr <= 0;

            if(wen) begin
                case(w_offset)

                NBY: begin
                    if(!busy) begin
                        case(wdata)
                        32'd0: i2c_nby <= 3'd1;
                        32'd1: i2c_nby <= 3'd1;
                        32'd2: i2c_nby <= 3'd2;
                        32'd3: i2c_nby <= 3'd3;
                        default: i2c_nby <= 3'd4; 
                        endcase
                    end
                    else wrerr <= 1;
                end

                ADR: begin
                    i2c_adr <= wdata[6:0];
                end

                RDR: begin
                    wrerr <= 1;
                end

                TDR: begin
                        tx <= i2c_tdr;
                end

                CFG: begin
                    if(!busy) begin
                        i2c_cfg <= wdata[3:0];
                    end
                    else wrerr <= 1;
                end
                default: wrerr<=1;
                endcase
            end

            if(ren) begin
                case(r_offset)
                NBY: rdata <= {29'd0, i2c_nby};
                ADR: rdata <= {25'd0, i2c_adr};
                RDR: rdata <= i2c_rdr;
                TDR: begin
                        rdata <= i2c_rdr;
                end
                CFG: rdata <= {28'd0, i2c_cfg};
                default: rderr <= 1;
                endcase
            end

            nby <= i2c_nby;
            slv_adr <= i2c_adr;
            confg <= i2c_cfg;
            if(tx_done) confg[1] <= 1;
            if(rx_done) confg[3] <= 1;
        end
    end


endmodule