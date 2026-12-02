`timescale 1ns/1ps

module tb_spi_master;

    reg clk, rst, start, miso;
    reg [7:0] tx_data;

    wire mosi, sclk, cs_n, busy, done;
    wire [7:0] rx_data;

    reg [7:0] slave_data;
    reg [7:0] tx_received;

    integer bit_index;
    integer test_count;

    spi_master #(.CLK_DIV(4)) DUT (
        .clk(clk),
        .rst(rst),
        .start(start),
        .tx_data(tx_data),
        .miso(miso),
        .mosi(mosi),
        .sclk(sclk),
        .cs_n(cs_n),
        .busy(busy),
        .done(done),
        .rx_data(rx_data)
    );

    // 100 MHz system clock
    always #5 clk = ~clk;

    // Capture master transmission
    always @(posedge sclk) begin
        if (!cs_n)
            tx_received = {tx_received[6:0], mosi};
    end

    // Simulated SPI slave
    always @(negedge sclk) begin
        if (!cs_n && bit_index < 7) begin
            bit_index = bit_index + 1;
            miso = slave_data[7-bit_index];
        end
    end

    // Normal transaction verification
    task run_transaction;
        input [7:0] master_data;
        input [7:0] slave_response;

        begin
            tx_data = master_data;
            slave_data = slave_response;
            miso = slave_response[7];

            tx_received = 0;
            bit_index = 0;

            @(negedge clk);
            start = 1;

            @(negedge clk);
            start = 0;

            // Verify active transaction
            wait(busy == 1);
            #1;

            if (cs_n !== 0) begin
                $display("CS TEST FAILED");
                $fatal(1);
            end

            // Try sending another start request while busy
            repeat(2) @(posedge sclk);

            @(negedge clk);
            tx_data = 8'hDE;
            start = 1;

            @(negedge clk);
            start = 0;
            tx_data = master_data;

            // Wait for completion
            wait(done == 1);
            #2;

            test_count = test_count + 1;

            $display("\nTest %0d", test_count);
            $display("Master TX : %h", tx_received);
            $display("Master RX : %h", rx_data);

            if (tx_received !== master_data ||
                rx_data !== slave_response) begin
                $display("DATA TEST FAILED");
                $fatal(1);
            end

            if (busy !== 0 || cs_n !== 1) begin
                $display("CONTROL TEST FAILED");
                $fatal(1);
            end

            if (done !== 1) begin
                $display("DONE TEST FAILED");
                $fatal(1);
            end

            // Done must clear on next system clock
            @(posedge clk);
            #1;

            if (done !== 0) begin
                $display("DONE PULSE TEST FAILED");
                $fatal(1);
            end

            $display("DATA, CONTROL AND BUSY-START TEST PASSED");

            wait(done == 0);
            #10;
        end
    endtask

    initial begin

        $dumpfile("spi_waveform.vcd");
        $dumpvars(0, tb_spi_master);

        clk = 0;
        rst = 1;
        start = 0;
        miso = 0;
        tx_data = 0;
        slave_data = 0;
        tx_received = 0;
        bit_index = 0;
        test_count = 0;

        #20;
        rst = 0;
        #20;

        $display("================================");
        $display("SPI MASTER ROBUST VERIFICATION");
        $display("================================");

        // Four different data patterns
        run_transaction(8'hA5, 8'h3C);
        run_transaction(8'hFF, 8'h00);
        run_transaction(8'h00, 8'hFF);
        run_transaction(8'h55, 8'hAA);

        // Reset during active transmission
        $display("\nTesting reset during active transfer");

        tx_data = 8'hF0;
        slave_data = 8'h0F;
        miso = slave_data[7];
        tx_received = 0;
        bit_index = 0;

        @(negedge clk);
        start = 1;

        @(negedge clk);
        start = 0;

        wait(busy == 1);
        repeat(2) @(posedge sclk);

        // Assert asynchronous reset
        #1;
        rst = 1;
        #2;

        if (cs_n !== 1 || busy !== 0 ||
            sclk !== 0 || done !== 0) begin
            $display("ACTIVE RESET TEST FAILED");
            $fatal(1);
        end

        $display("ACTIVE RESET TEST PASSED");

        #10;
        rst = 0;
        #20;

        // Check recovery after reset
        run_transaction(8'h96, 8'h69);

        $display("\n================================");
        $display("ALL TESTS PASSED");
        $display("Completed transactions: %0d", test_count);
        $display("Active reset test: PASSED");
        $display("================================");

        #20;
        $finish;

    end

endmodule
