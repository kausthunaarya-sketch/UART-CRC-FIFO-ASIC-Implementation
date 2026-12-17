`timescale 1ns / 1ps

module crc8_checker (
    input  wire [7:0] data_in,
    input  wire [7:0] crc_received,
    output wire       crc_error
);

    wire [7:0] crc_calculated;

    crc8 crc_unit (
        .data_in(data_in),
        .crc_out(crc_calculated)
    );

    assign crc_error = (crc_calculated != crc_received);

endmodule
