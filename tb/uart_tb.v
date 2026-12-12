`timescale 1ns / 1ps

module uart_tb;

    parameter PRESCALE = 3;

    reg clk;
    reg rst;

    reg [7:0] s_axis_tdata;
    reg s_axis_tvalid;
    wire s_axis_tready;

    wire [7:0] m_axis_tdata;
    wire m_axis_tvalid;
    reg m_axis_tready;

    reg rxd_manual;
    reg loopback_mode;
    wire rxd;
    wire txd;

    wire tx_busy;
    wire rx_busy;
    wire rx_overrun_error;
    wire rx_frame_error;

    reg [15:0] prescale;

    reg f4_active;
    reg frame_seen;
    reg overrun_seen;

    reg [7:0] expected [0:255];
    integer f4_rx_count;
    integer f4_mismatch;

    integer i;
    integer j;
    integer timeout;
    integer seed;

    assign rxd = loopback_mode ? txd : rxd_manual;

    always #5 clk = ~clk;

    uart uut (
        .clk(clk),
        .rst(rst),
        .s_axis_tdata(s_axis_tdata),
        .s_axis_tvalid(s_axis_tvalid),
        .s_axis_tready(s_axis_tready),
        .m_axis_tdata(m_axis_tdata),
        .m_axis_tvalid(m_axis_tvalid),
        .m_axis_tready(m_axis_tready),
        .rxd(rxd),
        .txd(txd),
        .tx_busy(tx_busy),
        .rx_busy(rx_busy),
        .rx_overrun_error(rx_overrun_error),
        .rx_frame_error(rx_frame_error),
        .prescale(prescale)
    );

    // Monitor error pulses and F4 loopback output handshakes.
    always @(posedge clk) begin
        if (!rst) begin
            if (rx_frame_error)
                frame_seen <= 1'b1;

            if (rx_overrun_error)
                overrun_seen <= 1'b1;

            if (f4_active && m_axis_tvalid && m_axis_tready) begin
                if (f4_rx_count < 256) begin
                    if (m_axis_tdata !== expected[f4_rx_count]) begin
                        f4_mismatch = f4_mismatch + 1;
                        $display("F4 MISMATCH index=%0d expected=%02x received=%02x",
                                 f4_rx_count, expected[f4_rx_count], m_axis_tdata);
                    end
                end else begin
                    f4_mismatch = f4_mismatch + 1;
                    $display("F4 received an unexpected extra byte");
                end

                f4_rx_count = f4_rx_count + 1;
            end
        end
    end

    // Reset the DUT and verify reset outputs.
    task reset_dut;
    begin
        rst = 1'b1;
        s_axis_tdata = 0;
        s_axis_tvalid = 0;
        m_axis_tready = 0;
        rxd_manual = 1'b1;
        loopback_mode = 1'b0;
        f4_active = 1'b0;
        f4_rx_count = 0;
        f4_mismatch = 0;
        frame_seen = 1'b0;
        overrun_seen = 1'b0;

        repeat (4) @(posedge clk);
        #1;

        if (txd !== 1'b1 ||
            tx_busy !== 1'b0 ||
            rx_busy !== 1'b0 ||
            m_axis_tvalid !== 1'b0 ||
            rx_overrun_error !== 1'b0 ||
            rx_frame_error !== 1'b0 ||
            s_axis_tready !== 1'b0) begin
            $fatal(1, "Reset test failed");
        end

        @(negedge clk);
        rst = 1'b0;
        repeat (2) @(posedge clk);
    end
    endtask

    // Send one byte using the AXI-stream input handshake.
    task send_tx_byte;
        input [7:0] value;
    begin
        @(negedge clk);
        while (s_axis_tready !== 1'b1)
            @(negedge clk);

        s_axis_tdata = value;
        s_axis_tvalid = 1'b1;

        @(posedge clk);
        #1;
        s_axis_tvalid = 1'b0;
    end
    endtask

    // Drive a complete UART frame into the receiver.
    // stop_bit=1 gives a valid stop bit; stop_bit=0 creates a framing error.
    task drive_rx_frame;
        input [7:0] value;
        input stop_bit;
        integer k;
    begin
        @(negedge clk);
        rxd_manual = 1'b0;
        repeat (8 * PRESCALE) @(negedge clk);

        for (k = 0; k < 8; k = k + 1) begin
            rxd_manual = value[k];
            repeat (8 * PRESCALE) @(negedge clk);
        end

        rxd_manual = stop_bit;
        repeat (8 * PRESCALE) @(negedge clk);

        rxd_manual = 1'b1;
        repeat (2) @(negedge clk);
    end
    endtask

    initial begin
        clk = 0;
        rst = 1;
        s_axis_tdata = 0;
        s_axis_tvalid = 0;
        m_axis_tready = 0;
        rxd_manual = 1;
        loopback_mode = 0;
        prescale = PRESCALE;
        f4_active = 0;
        frame_seen = 0;
        overrun_seen = 0;
        f4_rx_count = 0;
        f4_mismatch = 0;

        $dumpfile("results/uart_tb.vcd");
        $dumpvars(0, uart_tb);

        // F1: Reset
        reset_dut();
        $display("PASS F1: Reset");

        // F2: Transmit one byte and check start, data and stop bits.
        m_axis_tready = 1'b1;
        send_tx_byte(8'hA5);

        // Sample the middle of the start bit.
        repeat (4 * PRESCALE) @(posedge clk);
        #1;
        if (txd !== 1'b0)
            $fatal(1, "F2 failed: start bit was not low");

        // Sample the eight data bits, LSB first.
        for (j = 0; j < 8; j = j + 1) begin
            repeat (8 * PRESCALE) @(posedge clk);
            #1;
            if (txd !== ((8'hA5 >> j) & 1))
                $fatal(1, "F2 failed: incorrect data bit %0d", j);
        end

        // Sample the stop bit.
        repeat (8 * PRESCALE) @(posedge clk);
        #1;
        if (txd !== 1'b1)
            $fatal(1, "F2 failed: stop bit was not high");

        timeout = 0;
        while (tx_busy && timeout < 1000) begin
            @(negedge clk);
            timeout = timeout + 1;
        end

        if (tx_busy)
            $fatal(1, "F2 failed: transmitter did not become idle");

        $display("PASS F2: UART transmission waveform");

        // F3: Receive one valid byte.
        reset_dut();
        m_axis_tready = 1'b0;
        drive_rx_frame(8'h3C, 1'b1);

        timeout = 0;
        while (m_axis_tvalid !== 1'b1 && timeout < 1000) begin
            @(negedge clk);
            timeout = timeout + 1;
        end

        if (m_axis_tvalid !== 1'b1)
            $fatal(1, "F3 failed: receiver did not produce valid data");

        if (m_axis_tdata !== 8'h3C)
            $fatal(1, "F3 failed: expected 3C, received %02x", m_axis_tdata);

        $display("PASS F3: UART reception");

        // Release the received byte.
        @(negedge clk);
        m_axis_tready = 1'b1;
        @(negedge clk);
        m_axis_tready = 1'b0;

        // F4: Loop back 256 random bytes from TX to RX.
        reset_dut();
        m_axis_tready = 1'b1;
        loopback_mode = 1'b1;
        f4_rx_count = 0;
        f4_mismatch = 0;
        seed = 32'h13579BDF;

        for (i = 0; i < 256; i = i + 1)
            expected[i] = $random(seed);

        f4_active = 1'b1;

        for (i = 0; i < 256; i = i + 1)
            send_tx_byte(expected[i]);

        timeout = 0;
        while (f4_rx_count < 256 && timeout < 2000) begin
            @(negedge clk);
            timeout = timeout + 1;
        end

        f4_active = 1'b0;

        if (f4_rx_count != 256)
            $fatal(1, "F4 failed: received %0d of 256 bytes", f4_rx_count);

        if (f4_mismatch != 0)
            $fatal(1, "F4 failed: %0d data mismatches", f4_mismatch);

        $display("PASS F4: 256-byte loopback, 0 mismatches");

        // F5: Invalid stop bit must raise framing error.
        reset_dut();
        m_axis_tready = 1'b1;
        frame_seen = 1'b0;

        drive_rx_frame(8'hA6, 1'b0);

        if (frame_seen !== 1'b1)
            $fatal(1, "F5 failed: framing error was not detected");

        $display("PASS F5: Framing error detection");

        // F6: A second byte while the first is unread must raise overrun.
        reset_dut();
        m_axis_tready = 1'b0;
        overrun_seen = 1'b0;

        drive_rx_frame(8'h12, 1'b1);

        timeout = 0;
        while (m_axis_tvalid !== 1'b1 && timeout < 1000) begin
            @(negedge clk);
            timeout = timeout + 1;
        end

        if (m_axis_tvalid !== 1'b1)
            $fatal(1, "F6 failed: first byte was not received");

        // Leave the first byte unread and send another.
        drive_rx_frame(8'h34, 1'b1);

        if (overrun_seen !== 1'b1)
            $fatal(1, "F6 failed: overrun error was not detected");

        $display("PASS F6: Overrun error detection");

        $display("-----------------------------------------");
        $display("ALL TESTS PASSED: F1 through F6");
        $display("-----------------------------------------");

        $finish;
    end

endmodule
