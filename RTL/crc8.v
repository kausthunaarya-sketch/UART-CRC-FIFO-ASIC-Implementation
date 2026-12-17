`timescale 1ns / 1ps

module crc8 (
    input  wire [7:0] data_in,
    output reg  [7:0] crc_out
);

    integer i;
    reg [7:0] crc;

    always @(*) begin
        crc = 8'h00;

        for (i = 7; i >= 0; i = i - 1) begin
            if (crc[7] ^ data_in[i])
                crc = {crc[6:0], 1'b0} ^ 8'h07;
            else
                crc = {crc[6:0], 1'b0};
        end

        crc_out = crc;
    end

endmodule
