module i2c_top #(
    parameter int unsigned SH_WIDTH = 8,
    parameter int unsigned CLK_FREQ_HZ = 50_000_000,
    parameter int unsigned I2C_FREQ_HZ = 400_000,
    parameter int ADDR_WIDTH = 32,
    parameter int DATA_WIDTH = 32
) (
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



    output logic AWREADY,
    output logic WREADY,
    output logic BVALID,
    output logic[1:0] BRESP,
    output logic ARREADY,
    output logic RVALID,
    output logic[DATA_WIDTH-1:0] RDATA,
    output logic[1:0] RRESP,

    inout logic sda,
    inout logic scl
);

        typedef enum logic[1:0] {
        PIN_NOP = 2'b00,
        PIN_NOP2 = 2'b01,
        PIN_START = 2'b10,
        PIN_STOP = 2'b11
    }cmd_pin;

    typedef enum logic[1:0] {
        RW_NOP = 2'b00,
        RW_NOP1 = 2'b01,
        RW_READ = 2'b10,
        RW_WRITE = 2'b11
    }rw_cmd;

    typedef enum logic[1:0] {
        N_ACK_NOP = 2'b00,
        N_ACK_NOP1 = 2'b01,
        N_ACK_NACK = 2'b10,
        N_ACK_ACK = 2'b11
    }nack_cmd;

      typedef enum logic[2:0]{
        TIMING_IDLE,
        TIMING_START,
        TIMING_DATA,
        TIMING_STOP,
        TIMING_BUSFREE
    }tmode;


    logic reg_wr_en, reg_rd_en, reg_wr_err, reg_rd_err;
    logic[ADDR_WIDTH-1:0] reg_wr_addr, reg_rd_addr;
    logic[DATA_WIDTH-1:0] reg_wr_data, reg_rd,data;
    logic[31:0] rx, tx;
    logic tx_done, rx_done, controller_busy, bus_busy, pin_busy;
    logic[2:0] nby;
    logic[6:0] slv_adr;
    logic[3:0] confg;
    logic start_done, stop_done, ack_done;
    logic nack, cmd_done, rx_sh_busy, tx_sh_busy;
    logic[7:0] rx_data_byte, tx_data_byte;
    cmd_pin start_stop;
    rw_cmd read_write_cmd;
    nack_cmd nack_ack_cmd;
    logic rx_din, next_data;
    logic[7:0] rx_dout;
    logic tx_dout;
    logic pin_write_en;
    logic scl_in, clk_start, clk_stop, phase;
    logic data_tick, start_tick, stop_tick, bus_free_tick;
    tmode timing_mode;

    i2c_axi_lite_slave #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) i2c_bridge (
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

    i2c_reg #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) reg_bank (
        .clk(ACLK),
        .rst_n(ARESETn),
        .waddr(reg_wr_addr),
        .wdata(reg_wr_data),
        .raddr(reg_rd_addr),
        .wen(reg_wr_en),
        .ren(reg_rd_en),
        .rx(rx),
        .rx_done(rx_done),
        .tx_done(tx_done),
        .controller_busy(controller_busy),
        .bus_busy(bus_busy),
        .pin_busy(pin_busy),
        .rdata(reg_rd_data),
        .rderr(reg_rd_err),
        .wrerr(reg_wr_err),
        .nby(nby),
        .slv_adr(slv_adr),
        .tx(tx),
        .confg(confg)
    );

    i2c_controller #() main_controller (
        .clk(ACLK),
        .rst_n(ARESETn),
        .nby(nby),
        .tx(tx),
        .rx_data_byte(rx_data_byte),
        .confg(confg),
        .slv_adr(slv_adr),
        .stop_done(stop_done),
        .start_done(start_done),
        .tx_done(tx_done),
        .rx_done(rx_done),
        .ack_done(ack_done),
        .nack(nack),
        .bus_busy(bus_busy),
        .pin_busy(pin_busy),
        .cmd_done(cmd_done),
        .rx_sh_busy(rx_sh_busy),
        .tx_sh_busy(tx_sh_busy),
        .controller_busy(controller_busy),
        .rx(rx),
        .start_stop(start_stop),
        .read_write_cmd(read_write_cmd),
        .nack_ack_cmd(nack_ack_cmd)
    );

    i2c_shift_register #(
        .WIDTH(SH_WIDTH)
    ) sh_register (
        .clk(ACLK),
        .rst_n(ARESETn),
        .tx_din(tx_data_byte),
        .rx_din(rx_din),
        .next_data(next_data),
        .pin_busy(pin_busy),
        .controller_busy(controller_busy),
        .read_write(read_write_cmd),
        .rx_dout(rx_data_byte),
        .tx_dout(tx_dout),
        .rx_sh_busy(rx_sh_busy),
        .tx_sh_busy(tx_sh_busy),
        .tx_done(tx_done),
        .rx_done(rx_done),
        .pin_write_en(pin_write_en)
    );

    i2c_tim_gen #(
        .CLK_FREQ_HZ(CLK_FREQ_HZ),
        .I2C_FREQ_HZ(I2C_FREQ_HZ)
    ) timing_generator (
        .clk(ACLK),
        .rst_n(ARESETn),
        .scl_in(scl_in),
        .start(clk_start),
        .stop(clk_stop),
        .timing_mode(timing_mode),
        .phase(phase),
        .data_tick(data_tick),
        .start_tick(start_tick),
        .stop_tick(stop_tick),
        .bus_free_tick(bus_free_tick)
    );

    i2c_pin #() pin_controller (
        .clk(ACLK),
        .rst_n(ARESETn),
        .data_tick(data_tick),
        .start_tick(start_tick),
        .stop_tick(stop_tick),
        .bus_free_tick(bus_free_tick),
        .phase(phase),
        .sh_din(tx_dout),
        .scl(scl),
        .sda(sda),
        .rw(read_write_cmd),
        .start_stop(start_stop),
        .rx_nack_ack(nack_ack_cmd),
        .pin_write_en(pin_write_en),
        .pin_busy(pin_busy),
        .bus_busy(bus_busy),
        .scl_out(scl_in),
        .clk_start(clk_start),
        .clk_stop(clk_stop),
        .timing_mode(timing_mode),
        .start_done(start_done),
        .stop_done(stop_done),
        .next_data(next_data),
        .sh_dout(rx_din),
        .ack_done(ack_done),
        .tx_nack_ack(nack)
    );



endmodule