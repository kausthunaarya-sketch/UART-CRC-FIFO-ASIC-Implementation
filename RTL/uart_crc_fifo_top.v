`timescale 1ns / 1ps

module uart_crc_fifo_top (
    input  wire       reset,
    input  wire       txclk,
    input  wire       rxclk,
    input  wire       send,
    input  wire [7:0] data_in,

    output wire       uart_tx,
    output reg        tx_done,
    output reg  [7:0] received_data,
    output reg        data_valid,
    output reg        crc_error,
    output wire       fifo_full,
    output wire       fifo_empty
);

    // =========================================================
    // UART SIGNALS
    // =========================================================

    reg        ld_tx_data;
    reg  [7:0] tx_data;
    reg        tx_enable;
    wire       tx_empty;

    reg        uld_rx_data;
    wire [7:0] rx_data;
    reg        rx_enable;
    wire       rx_empty;


    // =========================================================
    // FIFO SIGNALS
    // =========================================================

    reg        fifo_wr_en;
    reg        fifo_rd_en;
    reg  [7:0] fifo_din;
    wire [7:0] fifo_dout;

    reg        fifo_read_pending;
    reg        fifo_capture_pending;


    // =========================================================
    // CRC SIGNALS
    // =========================================================

    wire [7:0] crc_generated;
    wire       crc_mismatch;


    // =========================================================
    // TRANSMITTER STATES
    // =========================================================

    localparam TX_IDLE       = 3'd0;
    localparam TX_LOAD_DATA  = 3'd1;
    localparam TX_WAIT_DATA  = 3'd2;
    localparam TX_LOAD_CRC   = 3'd3;
    localparam TX_WAIT_CRC   = 3'd4;
    localparam TX_START_DATA = 3'd5;
    localparam TX_START_CRC  = 3'd6;

    reg [2:0] tx_state;
    reg [7:0] saved_data;


    // =========================================================
    // RECEIVER STATES AND CONTROL
    // =========================================================

    localparam RX_DATA = 1'b0;
    localparam RX_CRC  = 1'b1;

    reg       rx_state;
    reg       rx_unload_pending;
    reg       rx_process_pending;
    reg [7:0] saved_rx_data;


    // =========================================================
    // UART TRANSMITTER AND RECEIVER
    // =========================================================

    uart uart_unit (
        .reset       (reset),
        .txclk       (txclk),
        .ld_tx_data  (ld_tx_data),
        .tx_data     (tx_data),
        .tx_enable   (tx_enable),
        .tx_out      (uart_tx),
        .tx_empty    (tx_empty),

        .rxclk       (rxclk),
        .uld_rx_data (uld_rx_data),
        .rx_data     (rx_data),
        .rx_enable   (rx_enable),
        .rx_in       (uart_tx),
        .rx_empty    (rx_empty)
    );


    // =========================================================
    // 16-ENTRY, 8-BIT RECEIVE FIFO
    // =========================================================

    fifo #(
        .DATA_WIDTH (8),
        .DEPTH      (16)
    ) receive_fifo (
        .clk   (rxclk),
        .rst   (reset),
        .wr_en (fifo_wr_en),
        .rd_en (fifo_rd_en),
        .din   (fifo_din),
        .dout  (fifo_dout),
        .full  (fifo_full),
        .empty (fifo_empty)
    );


    // =========================================================
    // CRC-8 GENERATOR AND CHECKER
    // =========================================================

    crc8 crc_generator (
        .data_in (saved_data),
        .crc_out (crc_generated)
    );

    crc8_checker crc_checker (
        .data_in    (saved_rx_data),
        .crc_received(rx_data),
        .crc_error  (crc_mismatch)
    );


    // =========================================================
    // TRANSMITTER CONTROLLER
    //
    // Transmits:
    //   1. Original data byte
    //   2. CRC-8 byte
    //
    // Separate START states prevent the controller from
    // mistaking the initial tx_empty=1 for transmission
    // completion.
    // =========================================================

    always @(posedge txclk or posedge reset) begin
        if (reset) begin
            tx_state   <= TX_IDLE;
            saved_data <= 8'h00;
            tx_data    <= 8'h00;
            ld_tx_data <= 1'b0;
            tx_enable  <= 1'b0;
            tx_done    <= 1'b0;
        end else begin

            // Default pulse signals
            ld_tx_data <= 1'b0;
            tx_done    <= 1'b0;

            case (tx_state)

                TX_IDLE: begin
                    tx_enable <= 1'b0;

                    if (send) begin
                        saved_data <= data_in;
                        tx_state   <= TX_LOAD_DATA;
                    end
                end


                // Load the original data byte into the UART.
                TX_LOAD_DATA: begin
                    if (tx_empty) begin
                        tx_data    <= saved_data;
                        ld_tx_data <= 1'b1;
                        tx_enable  <= 1'b0;
                        tx_state   <= TX_START_DATA;
                    end
                end


                // Wait until the UART accepts the byte.
                TX_START_DATA: begin
                    if (!tx_empty) begin
                        tx_enable <= 1'b1;
                        tx_state  <= TX_WAIT_DATA;
                    end
                end


                // Wait for the original byte to finish.
                TX_WAIT_DATA: begin
                    if (tx_empty) begin
                        tx_enable <= 1'b0;
                        tx_state  <= TX_LOAD_CRC;
                    end
                end


                // Load the CRC byte into the UART.
                TX_LOAD_CRC: begin
                    if (tx_empty) begin
                        tx_data    <= crc_generated;
                        ld_tx_data <= 1'b1;
                        tx_enable  <= 1'b0;
                        tx_state   <= TX_START_CRC;
                    end
                end


                // Wait until the UART accepts the CRC byte.
                TX_START_CRC: begin
                    if (!tx_empty) begin
                        tx_enable <= 1'b1;
                        tx_state  <= TX_WAIT_CRC;
                    end
                end


                // Wait for the CRC byte to finish.
                TX_WAIT_CRC: begin
                    if (tx_empty) begin
                        tx_enable <= 1'b0;
                        tx_done   <= 1'b1;
                        tx_state  <= TX_IDLE;
                    end
                end


                default: begin
                    tx_state  <= TX_IDLE;
                    tx_enable <= 1'b0;
                end

            endcase
        end
    end


    // =========================================================
    // RECEIVER AND FIFO CONTROLLER
    //
    // The UART updates rx_data when uld_rx_data is sampled.
    // Separate unload and processing stages allow rx_data
    // to update before it is consumed by this controller.
    // =========================================================

    always @(posedge rxclk or posedge reset) begin
        if (reset) begin
            rx_enable           <= 1'b0;
            uld_rx_data         <= 1'b0;

            rx_state            <= RX_DATA;
            rx_unload_pending   <= 1'b0;
            rx_process_pending  <= 1'b0;
            saved_rx_data       <= 8'h00;

            fifo_wr_en          <= 1'b0;
            fifo_rd_en          <= 1'b0;
            fifo_din            <= 8'h00;

            fifo_read_pending   <= 1'b0;
            fifo_capture_pending <= 1'b0;

            received_data       <= 8'h00;
            data_valid          <= 1'b0;
            crc_error           <= 1'b0;
        end else begin

            rx_enable   <= 1'b1;
            uld_rx_data <= 1'b0;

            fifo_wr_en <= 1'b0;
            fifo_rd_en <= 1'b0;

            data_valid <= 1'b0;


            // -------------------------------------------------
            // Process a UART byte after rx_data has updated.
            // -------------------------------------------------

            if (rx_process_pending) begin
                rx_process_pending <= 1'b0;

                if (rx_state == RX_DATA) begin

                    // Save the received data for CRC checking.
                    saved_rx_data <= rx_data;

                    // Store original data bytes in the FIFO.
                    if (!fifo_full) begin
                        fifo_din   <= rx_data;
                        fifo_wr_en <= 1'b1;
                    end

                    rx_state <= RX_CRC;

                end else begin

                    // Compare received CRC with calculated CRC.
                    crc_error <= crc_mismatch;

                    rx_state <= RX_DATA;

                end
            end


            // -------------------------------------------------
            // UART unload and processing pipeline.
            // -------------------------------------------------

            if (rx_unload_pending) begin
                rx_unload_pending  <= 1'b0;
                rx_process_pending <= 1'b1;

            end else if (
                !rx_empty &&
                !rx_process_pending
            ) begin
                uld_rx_data       <= 1'b1;
                rx_unload_pending <= 1'b1;
            end


            // -------------------------------------------------
            // FIFO synchronous read pipeline.
            // -------------------------------------------------

            if (fifo_capture_pending) begin

                // Capture the FIFO output after its read.
                received_data        <= fifo_dout;
                data_valid           <= 1'b1;
                fifo_capture_pending <= 1'b0;

            end else if (fifo_read_pending) begin

                // Allow the FIFO read operation to complete.
                fifo_read_pending    <= 1'b0;
                fifo_capture_pending <= 1'b1;

            end else if (!fifo_empty) begin

                // Request the next FIFO read.
                fifo_rd_en         <= 1'b1;
                fifo_read_pending  <= 1'b1;

            end

        end
    end

endmodule
