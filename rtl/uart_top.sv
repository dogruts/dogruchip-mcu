module uart_top#(
    parameter UART_WIDTH = 8,
    parameter FIFO_DEPTH = 16,
    parameter TIMEOUT_BITS = 40,
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32
)(
    input logic ACLK,
    input logic ARESETn,
    input logic AWVALID,
    input logic[ADDR_WIDTH-1:0] AWADDR,
    input logic WVALID,
    input logic[DATA_WIDTH-1:0] WDATA,
    input logic BREADY,
    input logic ARVALID,
    input logic[ADDR_WIDTH-1:0] ARADDR,
    input logic RREADY,
    input logic rx_data,


    output logic AWREADY,
    output logic WREADY,
    output logic BVALID,
    output logic[1:0] BRESP,
    output logic ARREADY,
    output logic RVALID,
    output logic[DATA_WIDTH-1:0] RDATA,
    output logic[1:0] RRESP,
    output logic tx_data,
    output logic uart_irq
);

    logic reg_wr_en;
    logic reg_rd_en;
    logic reg_wr_err;
    logic reg_rd_err;
    logic[ADDR_WIDTH-1:0] reg_wr_addr;
    logic[DATA_WIDTH-1:0] reg_wr_data;
    logic[ADDR_WIDTH-1:0] reg_rd_addr;
    logic[DATA_WIDTH-1:0] reg_rd_data;
    logic tx_busy, rx_busy, tx_full, rx_empty, rx_full, tx_empty;
    logic[DATA_WIDTH-1:0] clocks_per_bit;
    logic[UART_WIDTH-1:0] tx;
    logic[UART_WIDTH-1:0] rx;
    logic[1:0] uart_stp;
    logic[2:0] uart_cfg;
    logic[1:0] uart_ovs;
    logic[5:0] uart_irqc;
    logic[5:0] uart_irqe;
    logic rx_clear, tx_clear, rx_tick, tx_tick;
    logic[4:0] oversample;
    logic rx_fifo_rden, rx_fifo_wren, tx_fifo_rden, tx_fifo_wren;
    logic[UART_WIDTH-1:0] tx_fifo_dout, rx_fifo_din;
    logic tx_done, rx_done;
    logic rx_overflow, rx_frame_err;
    logic tx_start;
    logic rx_sync_din;
    logic timeout;
    logic tx_half_tick;


    assign tx_start = !tx_done && !tx_busy && !tx_empty && uart_cfg[0] ;




    uart_axi_lite_slave #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) axi_bridge (
        .ACLK(ACLK),
        .ARESETn(ARESETn),
        .AWVALID(AWVALID),
        .AWADDR(AWADDR),
        .AWREADY(AWREADY),
        .WVALID(WVALID),
        .WDATA(WDATA),
        .WREADY(WREADY),
        .BREADY(BREADY),
        .BVALID(BVALID),
        .BRESP(BRESP),
        .ARVALID(ARVALID),
        .ARADDR(ARADDR),
        .ARREADY(ARREADY),
        .RREADY(RREADY),
        .RVALID(RVALID),
        .RDATA(RDATA),
        .RRESP(RRESP),
        .reg_wr_en(reg_wr_en),
        .reg_wr_addr(reg_wr_addr),
        .reg_wr_data(reg_wr_data),
        .reg_rd_en(reg_rd_en),
        .reg_rd_addr(reg_rd_addr),
        .reg_rd_data(reg_rd_data),
        .reg_wr_err(reg_wr_err),
        .reg_rd_err(reg_rd_err)
    );

    uart_reg #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    )  register_bank(
        .clk(ACLK),
        .rst_n(ARESETn),
        .waddr(reg_wr_addr),
        .wdata(reg_wr_data),
        .raddr(reg_rd_addr),
        .wen(reg_wr_en),
        .ren(reg_rd_en),
        .rx(rx_fifo_dout),
        .tx_busy(tx_busy),
        .rx_busy(rx_busy),
        .tx_full(tx_full),
        .tx_empty(tx_empty),
        .rx_empty(rx_empty),
        .rx_full(rx_full),
        .tx_done(tx_done),
        .rx_done(rx_done),
        .rdata(reg_rd_data),
        .rderr(reg_rd_err),
        .wrerr(reg_wr_err),
        .clocks_per_bit(clocks_per_bit),
        .tx(tx),
        .stop(uart_stp),
        .confg(uart_cfg),
        .ovs(uart_ovs),
        .irq_clear(uart_irqc),
        .irq_enable(uart_irqe),
        .tx_fifo_wren(tx_fifo_wren),
        .rx_fifo_rden(rx_fifo_rden)
    );

    uart_baud_rate_generator #() brg (
        .clk(ACLK),
        .rst_n(ARESETn),
        .cpb(clocks_per_bit),
        .ovs(uart_ovs),
        .rx_clear(rx_clear),
        .tx_clear(tx_clear),
        .rx_tick(rx_tick),
        .tx_tick(tx_tick),
        .tx_half_tick(tx_half_tick),
        .oversample(oversample)
    );

    sync_fifo #(
        .WIDTH(UART_WIDTH),
        .DEPTH(FIFO_DEPTH)
    ) tx_fifo (
        .clk(ACLK),
        .rst_n(ARESETn),
        .din(tx),
        .rden(tx_fifo_rden),
        .wren(tx_fifo_wren),
        .fifo_empty(tx_empty),
        .fifo_full(tx_full),
        .dout(tx_fifo_dout)
    );

    sync_fifo #(
        .WIDTH(UART_WIDTH),
        .DEPTH(FIFO_DEPTH)
    ) rx_fifo (
        .clk(ACLK),
        .rst_n(ARESETn),
        .din(rx),
        .rden(rx_fifo_rden),
        .wren(rx_fifo_wren),
        .fifo_empty(rx_empty),
        .fifo_full(rx_full),
        .dout(rx_fifo_dout)
    );

    uart_tx #(.WIDTH(UART_WIDTH)) tx_module (
        .clk(ACLK),
        .rst_n(ARESETn),
        .din(tx_fifo_dout),
        .tx_start(tx_start),
        .baud_tick(tx_tick),
        .baud_half_tick(tx_half_tick),
        .uart_stp(uart_stp),
        .dout(tx_data),
        .tx_busy(tx_busy),
        .fifo_rden(tx_fifo_rden),
        .tx_clear(tx_clear),
        .tx_done(tx_done)
    );

    uart_rx #(.WIDTH(UART_WIDTH)) rx_module (
        .clk(ACLK),
        .rst_n(ARESETn),
        .din(rx_sync_din),
        .baud_tick(rx_tick),
        .rx_full(rx_full),
        .oversample(oversample),
        .dout(rx),
        .fifo_wren(rx_fifo_wren),
        .rx_busy(rx_busy),
        .rx_clear(rx_clear),
        .rx_overflow(rx_overflow),
        .rx_frame_err(rx_frame_err),
        .rx_done(rx_done)
    );

    ffsync sync (
        .clk(ACLK),
        .rst_n(ARESETn),
        .din(rx_data),
        .dout(rx_sync_din)
    );

    uart_rx_timeout #(.WIDTH(UART_WIDTH), .TIMEOUTBIT(TIMEOUT_BITS)) 
    rx_timeout (
        .clk(ACLK),
        .rst_n(ARESETn),
        .rx_busy(rx_busy),
        .rx_empty(rx_empty),
        .fifo_wren(rx_fifo_wren),
        .fifo_read(reg_rd_en),
        .timeout_tick(tx_tick),
        .timeout(timeout)
    );

    uart_irq_controller irq (
        .clk(ACLK),
        .rst_n(ARESETn),
        .timeout(timeout),
        .tx_done(tx_done),
        .tx_empty(tx_empty),
        .rx_frame_err(rx_frame_err),
        .rx_overflow(rx_overflow),
        .tx_full(tx_full),
        .uart_irq_clear(uart_irqc),
        .uart_irq_enable(uart_irqe),
        .uart_irq(uart_irq)
    );
endmodule