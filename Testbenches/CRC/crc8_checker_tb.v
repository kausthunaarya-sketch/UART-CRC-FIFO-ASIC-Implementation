`timescale 1ns / 1ps

module crc8_checker_tb;

    reg [7:0] data_in;
    reg [7:0] crc_received;
    wire crc_error;

    integer errors;

    crc8_checker uut (
        .data_in(data_in),
        .crc_received(crc_received),
        .crc_error(crc_error)
    );

    initial begin
        errors = 0;

        $display("====================================");
        $display(" CRC ERROR DETECTION TEST");
        $display("====================================");

        // TEST 1: Correct data and CRC
        data_in = 8'h31;
        crc_received = 8'h97;
        #10;

        if (crc_error == 0)
            $display("PASS: Correct CRC detected successfully");
        else begin
            $display("FAIL: Correct CRC reported as an error");
            errors = errors + 1;
        end

        // TEST 2: Corrupted CRC
        data_in = 8'h31;
        crc_received = 8'h96;
        #10;

        if (crc_error == 1)
            $display("PASS: Corrupted CRC detected successfully");
        else begin
            $display("FAIL: Corrupted CRC was not detected");
            errors = errors + 1;
        end

        // TEST 3: Different data with the original CRC
        data_in = 8'h30;
        crc_received = 8'h97;
        #10;

        if (crc_error == 1)
            $display("PASS: Modified data detected successfully");
        else begin
            $display("FAIL: Modified data was not detected");
            errors = errors + 1;
        end

        $display("------------------------------------");

        if (errors == 0)
            $display("ALL CRC CHECKER TESTS PASSED");
        else
            $display("CRC CHECKER TESTS FAILED: %0d errors", errors);

        $display("====================================");

        $finish;
    end

endmodule
