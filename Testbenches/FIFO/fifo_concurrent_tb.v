`timescale 1ns / 1ps

module fifo_concurrent_tb;

    reg clk, rst;
    reg wr_en, rd_en;
    reg [7:0] din;

    wire [7:0] dout;
    wire full, empty;

    integer errors;
    integer i;

    fifo #(
        .DATA_WIDTH(8),
        .DEPTH(16)
    ) uut (
        .clk(clk),
        .rst(rst),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .din(din),
        .dout(dout),
        .full(full),
        .empty(empty)
    );

    // 10 ns clock
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    // Write one byte
    task write_byte(input [7:0] data);
        begin
            @(negedge clk);
            din = data;
            wr_en = 1;
            rd_en = 0;

            @(negedge clk);
            wr_en = 0;
        end
    endtask

    // Read one byte and compare it with the expected value
    task read_and_check(input [7:0] expected);
        begin
            @(negedge clk);
            wr_en = 0;
            rd_en = 1;

            @(posedge clk);
            #1;

            if (dout !== expected) begin
                $display("FAIL: Expected %h, received %h",
                         expected, dout);
                errors = errors + 1;
            end
            else begin
                $display("PASS: Read %h correctly", dout);
            end

            @(negedge clk);
            rd_en = 0;
        end
    endtask

    initial begin
        rst = 1;
        wr_en = 0;
        rd_en = 0;
        din = 0;
        errors = 0;

        $dumpfile("fifo_concurrent.vcd");
        $dumpvars(0, fifo_concurrent_tb);

        $display("========================================");
        $display(" FIFO CONCURRENT AND BOUNDARY TESTS");
        $display("========================================");

        // Reset
        repeat (2) @(negedge clk);
        rst = 0;
        @(negedge clk);

        if (empty && !full)
            $display("PASS: Reset and empty status");
        else begin
            $display("FAIL: Reset status");
            errors = errors + 1;
        end

        // TEST 1: Simultaneous read/write with existing data
        $display("\nTEST 1: Simultaneous read/write with data");

        write_byte(8'hA1);
        write_byte(8'hB2);

        @(negedge clk);
        din = 8'hC3;
        wr_en = 1;
        rd_en = 1;

        @(posedge clk);
        #1;

        if (dout === 8'hA1)
            $display("PASS: Simultaneous operation read A1");
        else begin
            $display("FAIL: Expected A1, received %h", dout);
            errors = errors + 1;
        end

        @(negedge clk);
        wr_en = 0;
        rd_en = 0;

        read_and_check(8'hB2);
        read_and_check(8'hC3);

        if (empty)
            $display("PASS: FIFO empty after reading all data");
        else begin
            $display("FAIL: FIFO should be empty");
            errors = errors + 1;
        end

        // TEST 2: Simultaneous read/write while full
        $display("\nTEST 2: Simultaneous read/write while full");

        for (i = 0; i < 16; i = i + 1)
            write_byte(i);

        if (full)
            $display("PASS: FIFO reached full condition");
        else begin
            $display("FAIL: FIFO did not become full");
            errors = errors + 1;
        end

        @(negedge clk);
        din = 8'hAA;
        wr_en = 1;
        rd_en = 1;

        @(posedge clk);
        #1;

        if (dout === 8'h00)
            $display("PASS: Oldest byte read correctly");
        else begin
            $display("FAIL: Expected 00, received %h", dout);
            errors = errors + 1;
        end

        @(negedge clk);
        wr_en = 0;
        rd_en = 0;

        if (full)
            $display("PASS: FIFO remains full");
        else begin
            $display("FAIL: FIFO should remain full");
            errors = errors + 1;
        end

        // Check that all remaining bytes and AA are stored in order
        $display("\nChecking remaining FIFO data");

        for (i = 1; i < 16; i = i + 1)
            read_and_check(i);

        read_and_check(8'hAA);

        if (empty)
            $display("PASS: Replacement byte verified; FIFO is empty");
        else begin
            $display("FAIL: FIFO should be empty after draining");
            errors = errors + 1;
        end

        // TEST 3: Simultaneous read/write while empty
        $display("\nTEST 3: Simultaneous read/write while empty");

        @(negedge clk);
        rst = 1;
        wr_en = 0;
        rd_en = 0;

        @(negedge clk);
        rst = 0;

        @(negedge clk);

        if (empty)
            $display("PASS: FIFO is empty before test");
        else begin
            $display("FAIL: FIFO should be empty before test");
            errors = errors + 1;
        end

        @(negedge clk);
        din = 8'hD4;
        wr_en = 1;
        rd_en = 1;

        @(posedge clk);
        #1;

        if (!empty)
            $display("PASS: FIFO accepted write during empty simultaneous request");
        else begin
            $display("FAIL: FIFO did not accept write");
            errors = errors + 1;
        end

        @(negedge clk);
        wr_en = 0;
        rd_en = 0;

        read_and_check(8'hD4);

        if (empty)
            $display("PASS: FIFO empty after reading D4");
        else begin
            $display("FAIL: FIFO should be empty after reading D4");
            errors = errors + 1;
        end

        // Final summary
        $display("\n========================================");

        if (errors == 0)
            $display("ALL CONCURRENT FIFO TESTS PASSED");
        else
            $display("FIFO TESTS FAILED: %0d errors", errors);

        $display("========================================");

        #20;
        $finish;
    end

endmodule
