module i2c_axi_lite_slave #(
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32
)(
    input logic ACLK,
    input logic ARESETn,

    input logic AWVALID,
    input logic[ADDR_WIDTH-1:0] AWADDR,
    output logic AWREADY,

    input logic WVALID,
    input logic[DATA_WIDTH-1:0] WDATA,
    output logic WREADY,

    input logic BREADY,
    output logic BVALID,
    output logic[1:0] BRESP,

    input logic ARVALID,
    input logic[ADDR_WIDTH-1:0] ARADDR,
    output logic ARREADY,

    input logic RREADY,
    output logic RVALID,
    output logic[DATA_WIDTH-1:0] RDATA,
    output logic[1:0] RRESP,
    

    output logic reg_wr_en,
    output logic[ADDR_WIDTH-1:0] reg_wr_addr,
    output logic[DATA_WIDTH-1:0] reg_wr_data,

    output logic reg_rd_en,
    output logic[ADDR_WIDTH-1:0] reg_rd_addr,
    input logic[DATA_WIDTH-1:0] reg_rd_data,

    input logic reg_wr_err,
    input logic reg_rd_err
    

);
    logic[ADDR_WIDTH-1:0] aw_addr;
    logic[DATA_WIDTH-1:0] w_data;
    logic aw_done, w_done;
    logic ar_done;
    logic[ADDR_WIDTH-1:0] ar_addr;

    always_ff @(posedge ACLK or negedge ARESETn) begin
        if(!ARESETn) begin
            AWREADY <= 1'b0;
            WREADY <= 1'b0;
            BVALID <= 1'b0;
            ARREADY <= 1'b0;
            RVALID <= 1'b0;
            aw_done <= 1'b0;
            w_done <= 1'b0;
            ar_done <= 1'b0;
            reg_wr_en <= 0;
            reg_rd_en <= 0;
        end
        else begin
            reg_wr_en <= 0;
            reg_rd_en <= 0;
            if(AWVALID && AWREADY) begin
                aw_addr <= AWADDR;
                AWREADY <= 1'b0;
                aw_done <= 1'b1;
            end
            else if(!BVALID && !aw_done) AWREADY <= 1'b1;
            if(WVALID && WREADY) begin
                w_data <= WDATA;
                WREADY <= 1'b0;
                w_done <= 1'b1;
            end
            else if(!BVALID && !w_done) WREADY <= 1'b1;
            if(w_done && aw_done) begin
                reg_wr_en <= 1;
                reg_wr_addr <= aw_addr;
                reg_wr_data <= w_data;
                BVALID <= 1'b1;
                BRESP <= {reg_wr_err, 1'b0};
                w_done <= 1'b0;
                aw_done <= 1'b0;
            end
            else reg_wr_en <= 0;
            if(BVALID) begin
                AWREADY <= 1'b0;
                WREADY <= 1'b0;
            end
            if(BVALID && BREADY) BVALID <= 1'b0;


            if(ARREADY && ARVALID) begin
                ARREADY <= 1'b0;
                ar_done <= 1'b1;
                reg_rd_addr <= ARADDR;
                reg_rd_en <= 1'b1;
            end
            else if (ar_done) begin
                ar_done <= 1'b0;
                RVALID <= 1'b1;
                RDATA <= reg_rd_data;
                RRESP <= {reg_rd_err, 1'b0};
            end
            
            else if(RVALID && RREADY) begin
                RVALID <= 1'b0;
                ARREADY <= 1'b1;
            end
            else if(!RVALID && !ar_done) begin
                ARREADY <= 1'b1;
            end
            else reg_rd_en <= 1'b0;
        end
    end
endmodule