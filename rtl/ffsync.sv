module ffsync(
    input logic clk,
    input logic rst_n,
    input logic din,
    output logic dout
);

    logic d1;

    always_ff @( posedge clk or negedge rst_n ) begin
        if(!rst_n) begin
            d1 <= 0;
            dout <= 0;
        end
        else begin
            d1 <= din;
            dout <= d1;
        end
    end

endmodule