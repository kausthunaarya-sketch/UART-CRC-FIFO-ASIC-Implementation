`timescale 1ns / 1ps

module uart_crc_fifo_tb;

    reg reset;
    reg txclk;
    reg rxclk;
    reg send;
    reg [7:0] data_in;

    wire uart_tx;
    wire tx_done;
    wire [7:0] received_data;
    wire data_valid;
    wire crc_error;
    wire fifo_full;
    wire fifo_empty;

    integer errors;
    reg received_expected_data;

    uart_crc_fifo_top uut (
        .reset(reset),
        .txclk(txclk),
        .rxclk(rxclk),
        .send(send),
        .data_in(data_in),
        .uart_tx(uart_tx),
        .tx_done(tx_done),
        .received_data(received_data),
        .data_valid(data_valid),
        .crc_error(crc_error),
        .fifo_full(fifo_full),
        .fifo_empty(fifo_empty)
    );

    // Transmitter clock: 160 ns period
    initial begin
        txclk = 1'b0;
        forever #80 txclk = ~txclk;
    end

    // Receiver clock: 10 ns period
    initial begin
        rxclk = 1'b0;
        forever #5 rxclk = ~rxclk;
    end

    // Temporary transmitter debug trace
    always @(posedge txclk) begin
        if (!reset) begin
            $display("TX DEBUG: time=%0t state=%0d send=%b ld_tx_data=%b tx_enable=%b tx_empty=%b tx_cnt=%0d tx_out=%b",
                     $time, uut.tx_state, send, uut.ld_tx_data,
                     uut.tx_enable, uut.tx_empty,
                     uut.uart_unit.tx_cnt, uart_tx);
        end
    end
    // Main integration test
    initial begin
        $dumpfile("uart_crc_fifo.vcd");
        $dumpvars(0, uart_crc_fifo_tb);

        reset = 1'b1;
        send = 1'b0;
        data_in = 8'h00;
        errors = 0;
        received_expected_data = 1'b0;

        $display("======================================");
        $display(" UART + FIFO + CRC INTEGRATION TEST");
        $display("======================================");

        // Hold reset, then release it.
        #200;
        @(negedge txclk);
        reset = 1'b0;

        // Send data byte 0x31.
        @(negedge txclk);
        data_in = 8'h31;
        send = 1'b1;

        @(negedge txclk);
        send = 1'b0;

        $display("Sent data byte: 0x31");
        $display("Expected CRC-8/ATM: 0x97");

        // Wait for the data byte to be received from the FIFO.
        // data_valid is asserted for one receiver-clock cycle.
        fork
            begin : receive_monitor
                forever begin
                    @(posedge rxclk);
                    if (data_valid) begin
                        $display("Received FIFO data: 0x%02h",
                                 received_data);

                        if (received_data == 8'h31) begin
                            $display("PASS: Original data received");
                            received_expected_data = 1'b1;
                        end else begin
                            $display("FAIL: Unexpected received data");
                            errors = errors + 1;
                        end
                    end
                end
            end

            begin : completion_monitor
                wait (tx_done === 1'b1);
                $display("UART transmission completed.");

                // Allow the receiver to finish processing the CRC.
                #5000;

                disable receive_monitor;

                $display("--------------------------------------");
                $display("Original data expected: 0x31");
                $display("CRC expected:           0x97");
                $display("Received data observed: %b",
                         received_expected_data);
                $display("CRC error output:       %b", crc_error);

                if (!received_expected_data) begin
                    $display("FAIL: Original data was not received");
                    errors = errors + 1;
                end

                if (crc_error === 1'b0) begin
                    $display("PASS: No CRC error reported");
                end else if (crc_error === 1'b1) begin
                    $display("FAIL: CRC error reported");
                    errors = errors + 1;
                end else begin
                    $display("FAIL: CRC error output is unknown");
                    errors = errors + 1;
                end

                $display("--------------------------------------");

                if (errors == 0)
                    $display("INTEGRATION TEST PASSED");
                else
                    $display("INTEGRATION TEST FAILED: %0d errors",
                             errors);

                $display("======================================");
                $finish;
            end

            begin : timeout_monitor
                #300000;
                $display("ERROR: Integration test timed out");
                $display("tx_done=%b", tx_done);
                $display("uart_tx=%b", uart_tx);
                $display("tx_empty=%b", uut.tx_empty);
                $display("tx_enable=%b", uut.tx_enable);
                $display("tx_state=%d", uut.tx_state);
                $display("rx_empty=%b", uut.rx_empty);
                $display("fifo_empty=%b", fifo_empty);
                $display("received_data=%h", received_data);
                $display("crc_error=%b", crc_error);
                $finish;
            end
        join_any
    end

endmodule

