`timescale 1ns / 1ps

module crc8_tb;

    reg  [7:0] data_in;
    wire [7:0] crc_out;

    integer errors;

    // Instantiate CRC-8 generator
    crc8 uut (
        .data_in(data_in),
        .crc_out(crc_out)
    );

    initial begin
        errors = 0;

        $dumpfile("crc8.vcd");
        $dumpvars(0, crc8_tb);

        $display("====================================");
        $display("       CRC-8 GENERATOR TEST");
        $display("====================================");

        // Test 1: Input 00
        data_in = 8'h00;
        #10;
        if (crc_out === 8'h00)
            $display("PASS: DATA=00 CRC=%h", crc_out);
        else begin
            $display("FAIL: DATA=00 CRC=%h Expected=00", crc_out);
            errors = errors + 1;
        end

        // Test 2: Input 01
        data_in = 8'h01;
        #10;
        if (crc_out === 8'h07)
            $display("PASS: DATA=01 CRC=%h", crc_out);
        else begin
            $display("FAIL: DATA=01 CRC=%h Expected=07", crc_out);
            errors = errors + 1;
        end
        // Test 3: Input 31
        // Test 3: Input 31
data_in = 8'h31;
#10;
if (crc_out === 8'h97)
    $display("PASS: DATA=31 CRC=%h", crc_out);
else begin
    $display("FAIL: DATA=31 CRC=%h Expected=97", crc_out);
    errors = errors + 1;
end
        // Test 4: Input FF
        data_in = 8'hFF;
        #10;
        if (crc_out === 8'hF3)
            $display("PASS: DATA=FF CRC=%h", crc_out);
        else begin
            $display("FAIL: DATA=FF CRC=%h Expected=F3", crc_out);
            errors = errors + 1;
        end

        $display("------------------------------------");

        if (errors == 0)
            $display("ALL CRC TESTS PASSED");
        else
            $display("CRC TESTS FAILED: %0d errors", errors);

        $display("====================================");

        #10;
        $finish;
    end

endmodule
