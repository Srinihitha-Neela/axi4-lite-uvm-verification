`timescale 1ns/1ps

module tb_axi_lite_master_slave;

    // AXI response codes
    localparam logic [1:0] OKAY   = 2'b00;
    localparam logic [1:0] SLVERR = 2'b10;
    localparam logic [1:0] DECERR = 2'b11;

    // Clock and reset
    logic aclk = 1'b0;
    logic aresetn;

    // Command interface
    logic        cmd_valid;
    logic        cmd_ready;
    logic        cmd_write;
    logic [31:0] cmd_addr;
    logic [31:0] cmd_wdata;
    logic [3:0]  cmd_wstrb;

    // Response interface
    logic        rsp_valid;
    logic [31:0] rsp_rdata;
    logic [1:0]  rsp_resp;

    // AXI write address channel
    logic [31:0] awaddr;
    logic [2:0]  awprot;
    logic        awvalid;
    logic        awready;

    // AXI write data channel
    logic [31:0] wdata;
    logic [3:0]  wstrb;
    logic        wvalid;
    logic        wready;

    // AXI write response channel
    logic [1:0]  bresp;
    logic        bvalid;
    logic        bready;

    // AXI read address channel
    logic [31:0] araddr;
    logic [2:0]  arprot;
    logic        arvalid;
    logic        arready;

    // AXI read data channel
    logic [31:0] rdata;
    logic [1:0]  rresp;
    logic        rvalid;
    logic        rready;

    // Peripheral inputs
    logic [31:0] status_i;
    logic [31:0] irq_set_i;

    // Test counters
    int unsigned pass_count = 0;
    int unsigned fail_count = 0;

    // AXI handshake counters
    int unsigned aw_count;
    int unsigned w_count;
    int unsigned b_count;
    int unsigned ar_count;
    int unsigned r_count;

    // 100 MHz clock
    always #5 aclk = ~aclk;

    // RTL master instantiation
    axi_lite_master master_dut (

        .aclk          (aclk),
        .aresetn       (aresetn),

        .cmd_valid     (cmd_valid),
        .cmd_ready     (cmd_ready),
        .cmd_write     (cmd_write),
        .cmd_addr      (cmd_addr),
        .cmd_wdata     (cmd_wdata),
        .cmd_wstrb     (cmd_wstrb),

        .rsp_valid     (rsp_valid),
        .rsp_rdata     (rsp_rdata),
        .rsp_resp      (rsp_resp),

        .m_axi_awaddr  (awaddr),
        .m_axi_awprot  (awprot),
        .m_axi_awvalid (awvalid),
        .m_axi_awready (awready),

        .m_axi_wdata   (wdata),
        .m_axi_wstrb   (wstrb),
        .m_axi_wvalid  (wvalid),
        .m_axi_wready  (wready),

        .m_axi_bresp   (bresp),
        .m_axi_bvalid  (bvalid),
        .m_axi_bready  (bready),

        .m_axi_araddr  (araddr),
        .m_axi_arprot  (arprot),
        .m_axi_arvalid (arvalid),
        .m_axi_arready (arready),

        .m_axi_rdata   (rdata),
        .m_axi_rresp   (rresp),
        .m_axi_rvalid  (rvalid),
        .m_axi_rready  (rready)
    );

    // RTL slave instantiation
    axi_lite_slave slave_dut (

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

    // Waveform generation
    initial begin

        $dumpfile("axi_lite_master_slave.vcd");
        $dumpvars(0, tb_axi_lite_master_slave);

    end

    // Global simulation timeout
    initial begin

        #100000;
        $fatal(1, "TIMEOUT: Simulation did not complete");

    end

    // Count AXI channel handshakes
    always_ff @(posedge aclk or negedge aresetn) begin

        if (!aresetn) begin

            aw_count <= 0;
            w_count  <= 0;
            b_count  <= 0;
            ar_count <= 0;
            r_count  <= 0;

        end else begin

            if (awvalid && awready)
                aw_count <= aw_count + 1;

            if (wvalid && wready)
                w_count <= w_count + 1;

            if (bvalid && bready)
                b_count <= b_count + 1;

            if (arvalid && arready)
                ar_count <= ar_count + 1;

            if (rvalid && rready)
                r_count <= r_count + 1;

        end

    end

    // Reset master and slave
    task automatic reset_dut();

        aresetn = 1'b0;

        cmd_valid = 1'b0;
        cmd_write = 1'b0;
        cmd_addr  = 32'h0000_0000;
        cmd_wdata = 32'h0000_0000;
        cmd_wstrb = 4'b0000;

        status_i  = 32'h0000_0000;
        irq_set_i = 32'h0000_0000;

        repeat (5) @(negedge aclk);

        aresetn = 1'b1;

        repeat (2) @(negedge aclk);

        $display("[INFO] Master and slave reset completed");

    endtask

    // Send a command to the RTL master
    task automatic send_command (

        input  logic        write_access,
        input  logic [31:0] addr,
        input  logic [31:0] data,
        input  logic [3:0]  strb,

        output logic [31:0] response_data,
        output logic [1:0]  response_code

    );

        // Drive command on falling edge
        @(negedge aclk);

        cmd_write = write_access;
        cmd_addr  = addr;
        cmd_wdata = data;
        cmd_wstrb = strb;
        cmd_valid = 1'b1;

        // Wait for command handshake
        do begin

            @(posedge aclk);

        end while (cmd_ready !== 1'b1);

        // Deassert command after acceptance
        @(negedge aclk);

        cmd_valid = 1'b0;

        // Change command inputs after acceptance
        // to verify internal command storage.
        cmd_addr  = 32'hFFFF_FFFF;
        cmd_wdata = 32'h0000_0000;
        cmd_wstrb = 4'b0000;
        cmd_write = !write_access;

        // Wait for transaction completion
        do begin

            @(posedge aclk);

        end while (rsp_valid !== 1'b1);

        // Capture response
        response_data = rsp_rdata;
        response_code = rsp_resp;

        @(negedge aclk);

    endtask

    // Write command checker
    task automatic check_write (

        input string       test_name,
        input logic [31:0] addr,
        input logic [31:0] data,
        input logic [3:0]  strb,
        input logic [1:0]  expected_resp

    );

        logic [31:0] actual_data;
        logic [1:0]  actual_resp;

        send_command(
            1'b1,
            addr,
            data,
            strb,
            actual_data,
            actual_resp
        );

        if ((actual_resp === expected_resp) &&
            (actual_data === 32'h0000_0000)) begin

            pass_count++;

            $display(
                "[PASS] %s | RESP=%02b",
                test_name,
                actual_resp
            );

        end else begin

            fail_count++;

            $error(
                "[FAIL] %s | Expected=%02b/00000000 Actual=%02b/%08h",
                test_name,
                expected_resp,
                actual_resp,
                actual_data
            );

        end

    endtask

    // Read command checker
    task automatic check_read (

        input string       test_name,
        input logic [31:0] addr,
        input logic [31:0] expected_data,
        input logic [1:0]  expected_resp

    );

        logic [31:0] actual_data;
        logic [1:0]  actual_resp;

        send_command(
            1'b0,
            addr,
            32'h0000_0000,
            4'b0000,
            actual_data,
            actual_resp
        );

        if ((actual_data === expected_data) &&
            (actual_resp === expected_resp)) begin

            pass_count++;

            $display(
                "[PASS] %s | DATA=%08h RESP=%02b",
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

    // Set hardware interrupt bits
    task automatic set_interrupts (

        input logic [31:0] mask

    );

        @(negedge aclk);

        irq_set_i = mask;

        @(negedge aclk);

        irq_set_i = 32'h0000_0000;

    endtask

    // Check total AXI handshake counts
    task automatic check_handshake_counts (

        input int unsigned expected_writes,
        input int unsigned expected_reads

    );

        if ((aw_count == expected_writes) &&
            (w_count  == expected_writes) &&
            (b_count  == expected_writes) &&
            (ar_count == expected_reads)  &&
            (r_count  == expected_reads)) begin

            pass_count++;

            $display(
                "[PASS] AXI handshake counts are correct"
            );

        end else begin

            fail_count++;

            $error(
                "[FAIL] AXI handshake count mismatch"
            );

        end

        $display("AW handshakes : %0d", aw_count);
        $display("W  handshakes : %0d", w_count);
        $display("B  handshakes : %0d", b_count);
        $display("AR handshakes : %0d", ar_count);
        $display("R  handshakes : %0d", r_count);

    endtask

    // Main integration test sequence
    initial begin

        reset_dut();

        // TEST 1: Reset values
        $display("\n--- TEST 1: RESET VALUES ---");

        check_read("CTRL reset",
                   32'h00, 32'h0000_0000, OKAY);

        check_read("STATUS reset",
                   32'h04, 32'h0000_0000, OKAY);

        check_read("INT_STATUS reset",
                   32'h08, 32'h0000_0000, OKAY);

        check_read("INT_ENABLE reset",
                   32'h0C, 32'h0000_0000, OKAY);

        check_read("DATA0 reset",
                   32'h10, 32'h0000_0000, OKAY);

        check_read("DATA1 reset",
                   32'h14, 32'h0000_0000, OKAY);

        check_read("VERSION constant",
                   32'h18, 32'h0001_0000, OKAY);

        check_read("SCRATCH reset",
                   32'h1C, 32'h0000_0000, OKAY);

        // TEST 2: Normal register writes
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

        // TEST 4: Read-only protection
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

        // TEST 5: W1C behavior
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

        // TEST 7: Partial writes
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

        // TEST 8: Consecutive commands
        $display("\n--- TEST 8: CONSECUTIVE COMMANDS ---");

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

        // TEST 9: Check for missing or duplicate
        // AXI channel transfers
        $display("\n--- TEST 9: HANDSHAKE COUNTS ---");

        check_handshake_counts(19, 29);

        // Simulation summary
        $display("\n================================");
        $display("    MASTER-SLAVE TEST SUMMARY");
        $display("================================");
        $display("Checks passed : %0d", pass_count);
        $display("Checks failed : %0d", fail_count);
        $display("Total checks  : %0d",
                 pass_count + fail_count);
        $display("================================");

        if (fail_count == 0) begin

            $display("RESULT: ALL INTEGRATION TESTS PASSED");
            $finish;

        end else begin

            $fatal(1, "RESULT: INTEGRATION TEST FAILED");

        end

    end

endmodule
