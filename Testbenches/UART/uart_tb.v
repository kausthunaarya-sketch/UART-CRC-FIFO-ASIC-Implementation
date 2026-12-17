`timescale 1ns / 1ps

module uart_tb;

reg        reset;
reg        txclk;
reg        rxclk;
reg        ld_tx_data;
reg [7:0]  tx_data;
reg        tx_enable;
wire       tx_out;
wire       tx_empty;

reg        uld_rx_data;
wire [7:0] rx_data;
reg        rx_enable;
wire       rx_in;
wire       rx_empty;

// Loopback: transmitter output connected to receiver input
assign rx_in = tx_out;

// UART instance
uart uut (
    .reset(reset),
    .txclk(txclk),
    .ld_tx_data(ld_tx_data),
    .tx_data(tx_data),
    .tx_enable(tx_enable),
    .tx_out(tx_out),
    .tx_empty(tx_empty),
    .rxclk(rxclk),
    .uld_rx_data(uld_rx_data),
    .rx_data(rx_data),
    .rx_enable(rx_enable),
    .rx_in(rx_in),
    .rx_empty(rx_empty)
);

// TX clock
initial begin
    txclk = 0;
    forever #80 txclk = ~txclk;
end

// RX clock - 16 times faster than TX clock
initial begin
    rxclk = 0;
    forever #5 rxclk = ~rxclk;
end

// Test procedure
initial begin

    // Initialize inputs
    reset       = 1;
    ld_tx_data  = 0;
    tx_data     = 8'b00000000;
    tx_enable   = 0;
    uld_rx_data = 0;
    rx_enable   = 0;

    // Reset
    #100;
    reset = 0;

    // Enable receiver
    rx_enable = 1;

    // Load data into transmitter
    #100;
    tx_data = 8'b01111111;
    ld_tx_data = 1;

    #160;
    ld_tx_data = 0;

    // Start transmission
    tx_enable = 1;

    // Wait for transmission to complete
    wait(tx_empty == 1);

    // Give receiver time to finish
    #200;

    // Unload received data
    uld_rx_data = 1;
    #20;
    uld_rx_data = 0;

    // Display result
    $display("====================================");
    $display("UART LOOPBACK TEST");
    $display("Transmitted Data = %b", tx_data);
    $display("Received Data    = %b", rx_data);

    if (rx_data == tx_data)
        $display("TEST PASSED");
    else
        $display("TEST FAILED");

    $display("====================================");

    #100;
    $finish;
end

// Generate waveform
initial begin
    $dumpfile("uart.vcd");
    $dumpvars(0, uart_tb);
end

endmodule

