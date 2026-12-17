`timescale 1ns / 1ps

module fifo_tb;

    parameter DATA_WIDTH = 8;
    parameter DEPTH = 16;

    reg clk;
    reg rst;
    reg wr_en;
    reg rd_en;
    reg [DATA_WIDTH-1:0] din;

    wire [DATA_WIDTH-1:0] dout;
    wire full;
    wire empty;

    integer i;
    integer errors;

    // Instantiate FIFO
    fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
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

    // 10 ns clock period
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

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

    task read_byte(input [7:0] expected);
        begin
            @(negedge clk);
            wr_en = 0;
            rd_en = 1;

            @(posedge clk);
            #1;

            if (dout !== expected) begin
                $display("FAIL: Expected %h, Received %h",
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

        $dumpfile("fifo.vcd");
        $dumpvars(0, fifo_tb);

        $display("================================");
        $display("       FIFO TEST STARTED");
        $display("================================");

        // Test 1: Reset
        repeat (2) @(negedge clk);
        rst = 0;
        @(negedge clk);

        if (empty && !full)
            $display("PASS: FIFO reset and empty status");
        else begin
            $display("FAIL: Reset status incorrect");
            errors = errors + 1;
        end

        // Test 2: Write and read data in order
        $display("\nTest 2: FIFO data order");

        write_byte(8'h11);
        write_byte(8'h22);
        write_byte(8'h33);

        read_byte(8'h11);
        read_byte(8'h22);
        read_byte(8'h33);

        if (empty)
            $display("PASS: FIFO empty after reading all data");
        else begin
            $display("FAIL: FIFO should be empty");
            errors = errors + 1;
        end

        // Test 3: Fill FIFO completely
        $display("\nTest 3: FIFO full condition");

        for (i = 0; i < DEPTH; i = i + 1)
            write_byte(i);

        if (full && !empty)
            $display("PASS: FIFO full status");
        else begin
            $display("FAIL: FIFO full status incorrect");
            errors = errors + 1;
        end

        // Test 4: Attempt write while full
        write_byte(8'hAA);

        if (full)
            $display("PASS: FIFO remains full after blocked write");
        else begin
            $display("FAIL: FIFO status changed unexpectedly");
            errors = errors + 1;
        end

        // Test 5: Drain FIFO
        $display("\nTest 5: Read all FIFO entries");

        for (i = 0; i < DEPTH; i = i + 1)
            read_byte(i);

        if (empty && !full)
            $display("PASS: FIFO empty after draining");
        else begin
            $display("FAIL: FIFO empty status incorrect");
            errors = errors + 1;
        end

        // Test 6: Attempt read while empty
        @(negedge clk);
        rd_en = 1;
        @(negedge clk);
        rd_en = 0;

        if (empty)
            $display("PASS: FIFO remains empty after blocked read");
        else begin
            $display("FAIL: FIFO status changed unexpectedly");
            errors = errors + 1;
        end

        $display("\n================================");

        if (errors == 0)
            $display("ALL FIFO TESTS PASSED");
        else
            $display("FIFO TESTS FAILED: %0d errors", errors);

        $display("================================");

        #20;
        $finish;
    end

endmodule
