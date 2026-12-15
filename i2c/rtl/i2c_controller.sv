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


module i2c_controller #() (
    input logic clk,
    input logic rst_n,
    input logic[2:0] nby,
    input logic[31:0] tx,
    input logic[7:0] rx_data_byte,
    input logic[3:0] confg,
    input logic[6:0] slv_adr,
    input logic stop_done,
    input logic start_done,
    input logic tx_done, rx_done,
    input logic ack_done,
    input logic nack, bus_busy, pin_busy, cmd_done,
    input logic rx_sh_busy, tx_sh_busy,
    output logic[7:0] tx_data_byte,
    output logic controller_busy,
    output logic[31:0] rx,
    output cmd_pin start_stop,
    output rw_cmd read_write_cmd,
    output nack_cmd nack_ack_cmd
);

    typedef enum{ 
        IDLE,
        START,
        ADDR,
        READ,
        WRITE,
        STOP
    }fsm;


    fsm state;

    logic[2:0] byte_cnt;
    logic tx_start, rx_start;
    logic rw;
    logic[31:0] rx_reg, tx_reg;
    logic[6:0] slv_adr_reg;
    logic[2:0] nby_reg;
    
    assign tx_start = confg[0] && !confg[2];
    assign rx_start = confg[2] && !confg[0];
    assign rw = rx_start;

    always_ff @( posedge clk or negedge rst_n ) begin
        if(!rst_n) begin
            tx_data_byte <= '0;
            byte_cnt <= '0;
            controller_busy <= 0;
            start_stop <= PIN_NOP;
            read_write_cmd <= RW_NOP;
            rx <= '0;
        end
        else begin
            slv_adr_reg <= slv_adr;
            nby_reg <= nby;
            start_stop <= PIN_NOP;
            read_write_cmd <= RW_NOP;
            nack_ack_cmd <= N_ACK_NOP;
            case(state)
                IDLE: begin
                    if(tx_start || rx_start) begin controller_busy <= 1; state <= START; end
                end
                START: begin
                    if(!pin_busy) start_stop <= PIN_START;
                    if(start_done) state <= ADDR;
                end
                ADDR: begin
                    if(!tx_sh_busy) tx_data_byte <= {slv_adr_reg, rw};
                    if(tx_done) begin
                        if(!nack) state <= rw ? READ : WRITE;
                        else state <= STOP;
                     end
                end
                READ: begin
                    if(!pin_busy) read_write_cmd <= RW_READ;
                    if(rx_done) begin
                        if(byte_cnt > nby_reg - 1) begin
                           rx <= rx_reg; 
                           if(!pin_busy) nack_ack_cmd <= N_ACK_NACK;
                           state <= STOP;
                        end
                        else begin 
                            if(!rx_sh_busy) begin rx_reg[byte_cnt * 8 +: 8] <= rx_data_byte; 
                            byte_cnt <= byte_cnt + 1; end
                            if(!pin_busy) nack_ack_cmd <= N_ACK_ACK; 

                        end 
                    end
                end
                WRITE: begin
                    if(!pin_busy) read_write_cmd <= RW_WRITE;
                    if(tx_done) begin
                        if(byte_cnt > nby_reg - 1)begin
                            state <= STOP;
                        end
                        else begin
                            if(ack_done) begin
                            if(nack) state <= STOP;
                            else begin if(!tx_sh_busy) begin tx_data_byte <= tx[byte_cnt * 8 +: 8]; 
                                byte_cnt <= byte_cnt + 1; end
                            end
                        end
                    end
                    end
                end
                STOP: begin
                    if(!pin_busy) begin start_stop <= PIN_STOP;
                        if(stop_done) begin
                    controller_busy <= 0;
                    state <= IDLE; end
                end
                end
                default: state <= IDLE;

            endcase
        end
    end

endmodule