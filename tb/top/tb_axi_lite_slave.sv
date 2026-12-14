`timescale 1ns/1ps

module tb_axi_lite_slave;

    localparam logic [1:0] OKAY   = 2'b00;
    localparam logic [1:0] SLVERR = 2'b10;
    localparam logic [1:0] DECERR = 2'b11;

    logic aclk = 1'b0;
    logic aresetn;

    logic [31:0] awaddr;
    logic [2:0]  awprot;
    logic        awvalid;
    logic        awready;

    logic [31:0] wdata;
    logic [3:0]  wstrb;
    logic        wvalid;
    logic        wready;

    logic [1:0]  bresp;
    logic        bvalid;
    logic        bready;

    logic [31:0] araddr;
    logic [2:0]  arprot;
    logic        arvalid;
    logic        arready;

    logic [31:0] rdata;
    logic [1:0]  rresp;
    logic        rvalid;
    logic        rready;

    logic [31:0] status_i;
    logic [31:0] irq_set_i;

    int unsigned pass_count = 0;
    int unsigned fail_count = 0;

    // Clock generation: 100 MHz
    always #5 aclk = ~aclk;

    // DUT instantiation
    axi_lite_slave dut (
        .aclk          (aclk),
        .aresetn       (aresetn),

        .s_axi_awaddr  (awaddr),
        .s_axi_awprot  (awprot),
        .s_axi_awvalid (awvalid),
        .s_axi_awready (awready),

        .s_axi_wdata   (wdata),
        .s_axi_wstrb   (wstrb),
        .s_axi_wvalid  (wvalid),
        .s_axi_wready  (wready),

        .s_axi_bresp   (bresp),
        .s_axi_bvalid  (bvalid),
        .s_axi_bready  (bready),

        .s_axi_araddr  (araddr),
        .s_axi_arprot  (arprot),
        .s_axi_arvalid (arvalid),
        .s_axi_arready (arready),

        .s_axi_rdata   (rdata),
        .s_axi_rresp   (rresp),
        .s_axi_rvalid  (rvalid),
        .s_axi_rready  (rready),

        .status_i      (status_i),
        .irq_set_i     (irq_set_i)
    );

    // Simulation timeout
    initial begin
        #100000;
        $fatal(1, "TIMEOUT: Simulation did not complete");
    end

    // Waveform generation
    initial begin
        $dumpfile("axi_lite_slave.vcd");
        $dumpvars(0, tb_axi_lite_slave);
    end

    // Reset task
    task automatic reset_dut();

        aresetn = 1'b0;

        awaddr  = 32'h0;
        awprot  = 3'b000;
        awvalid = 1'b0;

        wdata   = 32'h0;
        wstrb   = 4'b0000;
        wvalid  = 1'b0;

        bready  = 1'b0;

        araddr  = 32'h0;
        arprot  = 3'b000;
        arvalid = 1'b0;

        rready  = 1'b0;

        status_i  = 32'h0;
        irq_set_i = 32'h0;

        repeat (5) @(negedge aclk);

        aresetn = 1'b1;

        repeat (2) @(negedge aclk);

        $display("[INFO] Reset completed");

    endtask

    // AXI write transaction
    task automatic axi_write (
        input  logic [31:0] addr,
        input  logic [31:0] data,
        input  logic [3:0]  strb,
        input  int unsigned aw_delay,
        input  int unsigned w_delay,
        input  int unsigned b_delay,
        output logic [1:0]  response
    );

        fork

            // Write address channel
            begin
                @(negedge aclk);
                repeat (aw_delay) @(negedge aclk);

                awaddr  = addr;
                awvalid = 1'b1;

                do begin
                    @(posedge aclk);
                end while (awready !== 1'b1);

                @(negedge aclk);
                awvalid = 1'b0;
            end

            // Write data channel
            begin
                @(negedge aclk);
                repeat (w_delay) @(negedge aclk);

                wdata  = data;
                wstrb  = strb;
                wvalid = 1'b1;

                do begin
                    @(posedge aclk);
                end while (wready !== 1'b1);

                @(negedge aclk);
                wvalid = 1'b0;
            end

            // Write response channel
            begin
                wait (bvalid === 1'b1);

                @(negedge aclk);
                repeat (b_delay) @(negedge aclk);

                bready = 1'b1;

                do begin
                    @(posedge aclk);
                end while (bvalid !== 1'b1);

                response = bresp;

                @(negedge aclk);
                bready = 1'b0;
            end

        join

    endtask

    // AXI read transaction
    task automatic axi_read (
        input  logic [31:0] addr,
        input  int unsigned ar_delay,
        input  int unsigned r_delay,
        output logic [31:0] data,
        output logic [1:0]  response
    );

        @(negedge aclk);
        repeat (ar_delay) @(negedge aclk);

        araddr  = addr;
        arvalid = 1'b1;

        do begin
            @(posedge aclk);
        end while (arready !== 1'b1);

        @(negedge aclk);
        arvalid = 1'b0;

        wait (rvalid === 1'b1);

        repeat (r_delay) @(negedge aclk);

        rready = 1'b1;

        do begin
            @(posedge aclk);
        end while (rvalid !== 1'b1);

        data     = rdata;
        response = rresp;

        @(negedge aclk);
        rready = 1'b0;

    endtask

    // Write response checker
    task automatic check_write (
        input string       test_name,
        input logic [31:0] addr,
        input logic [31:0] data,
        input logic [3:0]  strb,
        input logic [1:0]  expected_resp,
        input int unsigned aw_delay = 0,
        input int unsigned w_delay  = 0,
        input int unsigned b_delay  = 0
    );

        logic [1:0] actual_resp;

        axi_write(
            addr,
            data,
            strb,
            aw_delay,
            w_delay,
            b_delay,
            actual_resp
        );

        if (actual_resp === expected_resp) begin

            pass_count++;

            $display(
                "[PASS] %s | BRESP=%02b",
                test_name,
                actual_resp
            );

        end else begin

            fail_count++;

            $error(
                "[FAIL] %s | Expected=%02b Actual=%02b",
                test_name,
                expected_resp,
                actual_resp
            );

        end

    endtask

    // Read data and response checker
    task automatic check_read (
        input string       test_name,
        input logic [31:0] addr,
        input logic [31:0] expected_data,
        input logic [1:0]  expected_resp,
        input int unsigned ar_delay = 0,
        input int unsigned r_delay  = 0
    );

        logic [31:0] actual_data;
        logic [1:0]  actual_resp;

        axi_read(
            addr,
            ar_delay,
            r_delay,
            actual_data,
            actual_resp
        );

        if ((actual_data === expected_data) &&
            (actual_resp === expected_resp)) begin

            pass_count++;

            $display(
                "[PASS] %s | DATA=%08h RRESP=%02b",
                test_name,
                actual_data,
                actual_resp
            );

        end else begin

            fail_count++;

            $error(
                "[FAIL] %s | Expected=%08h/%02b Actual=%08h/%02b",
                test_name,
                expected_data,
                expected_resp,
                actual_data,
                actual_resp
            );

        end

    endtask

    // Generate hardware interrupts
    task automatic set_interrupts (
        input logic [31:0] mask
    );

        @(negedge aclk);
        irq_set_i = mask;

        @(negedge aclk);
        irq_set_i = 32'h0;

    endtask

    // Main test sequence
    initial begin

        reset_dut();

        // TEST 1: Reset values
        $display("\n--- TEST 1: RESET VALUES ---");

        check_read("CTRL reset",
                   32'h00, 32'h0, OKAY);

        check_read("STATUS reset",
                   32'h04, 32'h0, OKAY);

        check_read("INT_STATUS reset",
                   32'h08, 32'h0, OKAY);

        check_read("INT_ENABLE reset",
                   32'h0C, 32'h0, OKAY);

        check_read("DATA0 reset",
                   32'h10, 32'h0, OKAY);

        check_read("DATA1 reset",
                   32'h14, 32'h0, OKAY);

        check_read("VERSION constant",
                   32'h18, 32'h0001_0000, OKAY);

        check_read("SCRATCH reset",
                   32'h1C, 32'h0, OKAY);

        // TEST 2: Read-write registers
        $display("\n--- TEST 2: RW REGISTERS ---");

        check_write("Write DATA0",
                    32'h10, 32'hDEAD_BEEF,
                    4'b1111, OKAY);

        check_read("Read DATA0",
                   32'h10, 32'hDEAD_BEEF, OKAY);

        check_write("Write DATA1",
                    32'h14, 32'h1234_5678,
                    4'b1111, OKAY);

        check_read("Read DATA1",
                   32'h14, 32'h1234_5678, OKAY);

        check_write("Write INT_ENABLE",
                    32'h0C, 32'h0000_00FF,
                    4'b1111, OKAY);

        check_read("Read INT_ENABLE",
                   32'h0C, 32'h0000_00FF, OKAY);

        // TEST 3: Reserved bits
        $display("\n--- TEST 3: RESERVED BITS ---");

        check_write("Write all CTRL bits",
                    32'h00, 32'hFFFF_FFFF,
                    4'b1111, OKAY);

        check_read("CTRL reserved bits remain zero",
                   32'h00, 32'h0000_000F, OKAY);

        // TEST 4: Read-only registers
        $display("\n--- TEST 4: RO REGISTERS ---");

        @(negedge aclk);
        status_i = 32'h0000_00A5;

        check_read("Read hardware STATUS",
                   32'h04, 32'h0000_00A5, OKAY);

        check_write("Illegal STATUS write",
                    32'h04, 32'hFFFF_FFFF,
                    4'b1111, SLVERR);

        check_read("STATUS unchanged",
                   32'h04, 32'h0000_00A5, OKAY);

        check_write("Illegal VERSION write",
                    32'h18, 32'hABCD_EF01,
                    4'b1111, SLVERR);

        check_read("VERSION unchanged",
                   32'h18, 32'h0001_0000, OKAY);

        // TEST 5: Write-one-to-clear
        $display("\n--- TEST 5: W1C ---");

        set_interrupts(32'h0000_00FF);

        check_read("Interrupt bits set",
                   32'h08, 32'h0000_00FF, OKAY);

        check_write("Clear selected interrupt bits",
                    32'h08, 32'h0000_0005,
                    4'b1111, OKAY);

        check_read("W1C result",
                   32'h08, 32'h0000_00FA, OKAY);

        check_write("Write zero to INT_STATUS",
                    32'h08, 32'h0000_0000,
                    4'b1111, OKAY);

        check_read("W1C zero preserves bits",
                   32'h08, 32'h0000_00FA, OKAY);

        check_write("Clear all interrupt bits",
                    32'h08, 32'hFFFF_FFFF,
                    4'b1111, OKAY);

        check_read("All interrupt bits cleared",
                   32'h08, 32'h0000_0000, OKAY);

        // TEST 6: Invalid addresses
        $display("\n--- TEST 6: INVALID ADDRESSES ---");

        check_write("Unmapped write",
                    32'h20, 32'hABCD_1234,
                    4'b1111, DECERR);

        check_read("Unmapped read",
                   32'h20, 32'h0000_0000, DECERR);

        check_read("Unaligned read",
                   32'h02, 32'h0000_0000, DECERR);

        // TEST 7: Partial byte writes
        $display("\n--- TEST 7: WSTRB ---");

        check_write("Initialize SCRATCH",
                    32'h1C, 32'h1122_3344,
                    4'b1111, OKAY);

        check_write("Partial SCRATCH write",
                    32'h1C, 32'hAABB_CCDD,
                    4'b0101, OKAY);

        check_read("Partial write result",
                   32'h1C, 32'h11BB_33DD, OKAY);

        check_write("Zero strobe write",
                    32'h1C, 32'hFFFF_FFFF,
                    4'b0000, OKAY);

        check_read("Zero strobe preserves register",
                   32'h1C, 32'h11BB_33DD, OKAY);

        set_interrupts(32'h0000_FFFF);

        check_write("Partial W1C write",
                    32'h08, 32'h0000_FFFF,
                    4'b0001, OKAY);

        check_read("Partial W1C result",
                   32'h08, 32'h0000_FF00, OKAY);

        // TEST 8: Independent channel timing
        $display("\n--- TEST 8: CHANNEL TIMING ---");

        check_write("AW arrives before W",
                    32'h10, 32'hAAAA_5555,
                    4'b1111, OKAY, 0, 5, 3);

        check_read("AW-first write result",
                   32'h10, 32'hAAAA_5555,
                   OKAY, 0, 5);

        check_write("W arrives before AW",
                    32'h14, 32'h5555_AAAA,
                    4'b1111, OKAY, 5, 0, 5);

        check_read("W-first write result",
                   32'h14, 32'h5555_AAAA,
                   OKAY, 3, 2);

        // TEST 9: Consecutive accesses
        $display("\n--- TEST 9: CONSECUTIVE ACCESSES ---");

        for (int unsigned i = 0; i < 5; i++) begin

            check_write(
                $sformatf("Consecutive write %0d", i),
                32'h1C,
                32'h1000_0000 + i,
                4'b1111,
                OKAY
            );

            check_read(
                $sformatf("Consecutive read %0d", i),
                32'h1C,
                32'h1000_0000 + i,
                OKAY
            );

        end

        // Simulation summary
        $display("\n================================");
        $display("       SIMULATION SUMMARY");
        $display("================================");
        $display("Checks passed : %0d", pass_count);
        $display("Checks failed : %0d", fail_count);
        $display("Total checks  : %0d",
                 pass_count + fail_count);
        $display("================================");

        if (fail_count == 0) begin
            $display("RESULT: ALL TESTS PASSED");
            $finish;
        end else begin
            $fatal(1, "RESULT: TEST FAILED");
        end

    end

endmodule
