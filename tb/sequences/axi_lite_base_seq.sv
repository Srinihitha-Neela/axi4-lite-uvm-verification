`ifndef AXI_LITE_BASE_SEQ_SV
`define AXI_LITE_BASE_SEQ_SV

class axi_lite_base_seq
    extends uvm_sequence #(axi_lite_item);

    `uvm_object_utils(axi_lite_base_seq)

    localparam bit [1:0] OKAY   = 2'b00;
    localparam bit [1:0] SLVERR = 2'b10;
    localparam bit [1:0] DECERR = 2'b11;

    int unsigned pass_count;
    int unsigned fail_count;

    function new(
        string name = "axi_lite_base_seq"
    );

        super.new(name);

    endfunction

    // Generate and check a write transaction
    task check_write(

        input string test_name,

        input bit [31:0] addr,
        input bit [31:0] data,
        input bit [3:0]  strb,

        input bit [1:0] expected_resp,

        input int unsigned aw_delay = 0,
        input int unsigned w_delay = 0,
        input int unsigned b_delay = 0

    );

        axi_lite_item req_item;
        axi_lite_item rsp_item;

        req_item =
            axi_lite_item::type_id::create(
                "req_item"
            );

        start_item(req_item);

        req_item.op   = AXI_WRITE;
        req_item.addr = addr;
        req_item.data = data;
        req_item.strb = strb;

        req_item.aw_delay = aw_delay;
        req_item.w_delay  = w_delay;

        req_item.ar_delay     = 0;
        req_item.bready_delay = b_delay;
        req_item.rready_delay = 0;

        finish_item(req_item);

        get_response(rsp_item);

        if (rsp_item.resp === expected_resp) begin

            pass_count++;

            `uvm_info(
                "CHECK",
                $sformatf(
                    "[PASS] %s | RESP=%02b",
                    test_name,
                    rsp_item.resp
                ),
                UVM_LOW
            )

        end else begin

            fail_count++;

            `uvm_error(
                "CHECK",
                $sformatf(
                    "[FAIL] %s Expected=%02b Actual=%02b",
                    test_name,
                    expected_resp,
                    rsp_item.resp
                )
            )

        end

    endtask

    // Generate and check a read transaction
    task check_read(

        input string test_name,

        input bit [31:0] addr,
        input bit [31:0] expected_data,
        input bit [1:0]  expected_resp,

        input int unsigned ar_delay = 0,
        input int unsigned r_delay = 0

    );

        axi_lite_item req_item;
        axi_lite_item rsp_item;

        req_item =
            axi_lite_item::type_id::create(
                "req_item"
            );

        start_item(req_item);

        req_item.op   = AXI_READ;
        req_item.addr = addr;
        req_item.data = 32'h0;
        req_item.strb = 4'b0000;

        req_item.aw_delay = 0;
        req_item.w_delay  = 0;

        req_item.ar_delay     = ar_delay;
        req_item.bready_delay = 0;
        req_item.rready_delay = r_delay;

        finish_item(req_item);

        get_response(rsp_item);

        if ((rsp_item.rdata === expected_data) &&
            (rsp_item.resp === expected_resp)) begin

            pass_count++;

            `uvm_info(
                "CHECK",
                $sformatf(
                    "[PASS] %s | DATA=%08h RESP=%02b",
                    test_name,
                    rsp_item.rdata,
                    rsp_item.resp
                ),
                UVM_LOW
            )

        end else begin

            fail_count++;

            `uvm_error(
                "CHECK",
                $sformatf(
                    "[FAIL] %s Expected=%08h/%02b Actual=%08h/%02b",
                    test_name,
                    expected_data,
                    expected_resp,
                    rsp_item.rdata,
                    rsp_item.resp
                )
            )

        end

    endtask

    // Main sequence
    task body();

        pass_count = 0;
        fail_count = 0;

        // TEST 1: Reset values
        `uvm_info(
            "TEST",
            "TEST 1: RESET VALUES",
            UVM_LOW
        )

        check_read(
            "CTRL reset",
            32'h00, 32'h0000_0000, OKAY
        );

        check_read(
            "STATUS reset",
            32'h04, 32'h0000_0000, OKAY
        );

        check_read(
            "INT_STATUS reset",
            32'h08, 32'h0000_0000, OKAY
        );

        check_read(
            "INT_ENABLE reset",
            32'h0C, 32'h0000_0000, OKAY
        );

        check_read(
            "DATA0 reset",
            32'h10, 32'h0000_0000, OKAY
        );

        check_read(
            "DATA1 reset",
            32'h14, 32'h0000_0000, OKAY
        );

        check_read(
            "VERSION constant",
            32'h18, 32'h0001_0000, OKAY
        );

        check_read(
            "SCRATCH reset",
            32'h1C, 32'h0000_0000, OKAY
        );

        // TEST 2: RW registers
        `uvm_info(
            "TEST",
            "TEST 2: RW REGISTERS",
            UVM_LOW
        )

        check_write(
            "Write DATA0",
            32'h10, 32'hDEAD_BEEF,
            4'b1111, OKAY
        );

        check_read(
            "Read DATA0",
            32'h10, 32'hDEAD_BEEF, OKAY
        );

        check_write(
            "Write DATA1",
            32'h14, 32'h1234_5678,
            4'b1111, OKAY
        );

        check_read(
            "Read DATA1",
            32'h14, 32'h1234_5678, OKAY
        );

        check_write(
            "Write INT_ENABLE",
            32'h0C, 32'h0000_00FF,
            4'b1111, OKAY
        );

        check_read(
            "Read INT_ENABLE",
            32'h0C, 32'h0000_00FF, OKAY
        );

        // TEST 3: Reserved bits
        `uvm_info(
            "TEST",
            "TEST 3: RESERVED BITS",
            UVM_LOW
        )

        check_write(
            "Write all CTRL bits",
            32'h00, 32'hFFFF_FFFF,
            4'b1111, OKAY
        );

        check_read(
            "CTRL reserved bits remain zero",
            32'h00, 32'h0000_000F, OKAY
        );

        // TEST 4: RO registers
        `uvm_info(
            "TEST",
            "TEST 4: RO REGISTERS",
            UVM_LOW
        )

        check_write(
            "Illegal STATUS write",
            32'h04, 32'hFFFF_FFFF,
            4'b1111, SLVERR
        );

        check_read(
            "STATUS unchanged",
            32'h04, 32'h0000_0000, OKAY
        );

        check_write(
            "Illegal VERSION write",
            32'h18, 32'hABCD_EF01,
            4'b1111, SLVERR
        );

        check_read(
            "VERSION unchanged",
            32'h18, 32'h0001_0000, OKAY
        );

        // TEST 5: Invalid addresses
        `uvm_info(
            "TEST",
            "TEST 5: INVALID ADDRESSES",
            UVM_LOW
        )

        check_write(
            "Unmapped write",
            32'h20, 32'hABCD_1234,
            4'b1111, DECERR
        );

        check_read(
            "Unmapped read",
            32'h20, 32'h0000_0000, DECERR
        );

        check_read(
            "Unaligned read",
            32'h02, 32'h0000_0000, DECERR
        );

        check_write(
            "Unaligned write",
            32'h03, 32'hFFFF_FFFF,
            4'b1111, DECERR
        );

        // TEST 6: WSTRB
        `uvm_info(
            "TEST",
            "TEST 6: WSTRB",
            UVM_LOW
        )

        check_write(
            "Initialize SCRATCH",
            32'h1C, 32'h1122_3344,
            4'b1111, OKAY
        );

        check_write(
            "Partial SCRATCH write",
            32'h1C, 32'hAABB_CCDD,
            4'b0101, OKAY
        );

        check_read(
            "Partial write result",
            32'h1C, 32'h11BB_33DD, OKAY
        );

        check_write(
            "Zero strobe write",
            32'h1C, 32'hFFFF_FFFF,
            4'b0000, OKAY
        );

        check_read(
            "Zero strobe preserves register",
            32'h1C, 32'h11BB_33DD, OKAY
        );

        // TEST 7: Independent AW and W timing
        `uvm_info(
            "TEST",
            "TEST 7: CHANNEL TIMING",
            UVM_LOW
        )

        // AW first, W delayed by 5 cycles
        check_write(
            "AW before W",
            32'h10, 32'hAAAA_5555,
            4'b1111, OKAY,
            0, 5, 0
        );

        check_read(
            "AW-first write result",
            32'h10, 32'hAAAA_5555, OKAY
        );

        // W first, AW delayed by 5 cycles
        check_write(
            "W before AW",
            32'h10, 32'h5555_AAAA,
            4'b1111, OKAY,
            5, 0, 0
        );

        check_read(
            "W-first write result",
            32'h10, 32'h5555_AAAA, OKAY
        );

        // TEST 8: Response backpressure
        `uvm_info(
            "TEST",
            "TEST 8: RESPONSE BACKPRESSURE",
            UVM_LOW
        )

        check_write(
            "Delayed BREADY",
            32'h14, 32'hCAFE_BABE,
            4'b1111, OKAY,
            0, 0, 5
        );

        check_read(
            "Delayed RREADY",
            32'h14, 32'hCAFE_BABE,
            OKAY, 0, 5
        );

        check_read(
            "Delayed ARVALID",
            32'h18, 32'h0001_0000,
            OKAY, 5, 0
        );

        // TEST 9: Consecutive transactions
        `uvm_info(
            "TEST",
            "TEST 9: CONSECUTIVE TRANSACTIONS",
            UVM_LOW
        )

        for (int unsigned i = 0; i < 5; i++) begin

            check_write(
                $sformatf("Consecutive write %0d", i),
                32'h1C,
                32'h2000_0000 + i,
                4'b1111,
                OKAY
            );

            check_read(
                $sformatf("Consecutive read %0d", i),
                32'h1C,
                32'h2000_0000 + i,
                OKAY
            );

        end

        // Sequence summary
        `uvm_info(
            "SEQ_SUMMARY",
            $sformatf(
                "\n================================\nUVM DIRECTED TEST SUMMARY\n================================\nChecks passed : %0d\nChecks failed : %0d\nTotal checks  : %0d\n================================",
                pass_count,
                fail_count,
                pass_count + fail_count
            ),
            UVM_NONE
        )

        if (fail_count == 0) begin

            `uvm_info(
                "SEQ_RESULT",
                "ALL UVM DIRECTED TESTS PASSED",
                UVM_NONE
            )

        end else begin

            `uvm_error(
                "SEQ_RESULT",
                "UVM DIRECTED TESTS FAILED"
            )

        end

    endtask

endclass

`endif
