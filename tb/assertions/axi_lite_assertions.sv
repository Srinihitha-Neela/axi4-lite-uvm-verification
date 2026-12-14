`ifndef AXI_LITE_ASSERTIONS_SV
`define AXI_LITE_ASSERTIONS_SV

// This file is included inside axi_lite_if.

int unsigned assertion_fail_count = 0;

// ========================================
// 1. WRITE ADDRESS CHANNEL
// ========================================

property aw_stable_p;

    @(posedge aclk)
    disable iff (!aresetn)

    (awvalid && !awready)
    |=>
    (awvalid && $stable(awaddr)
             && $stable(awprot));

endproperty

AW_STABLE: assert property (aw_stable_p)

else begin

    assertion_fail_count++;

    $error(
        "[SVA_FAIL] AW channel changed during stall"
    );

end


// ========================================
// 2. WRITE DATA CHANNEL
// ========================================

property w_stable_p;

    @(posedge aclk)
    disable iff (!aresetn)

    (wvalid && !wready)
    |=>
    (wvalid && $stable(wdata)
            && $stable(wstrb));

endproperty

W_STABLE: assert property (w_stable_p)

else begin

    assertion_fail_count++;

    $error(
        "[SVA_FAIL] W channel changed during stall"
    );

end


// ========================================
// 3. WRITE RESPONSE CHANNEL
// ========================================

property b_stable_p;

    @(posedge aclk)
    disable iff (!aresetn)

    (bvalid && !bready)
    |=>
    (bvalid && $stable(bresp));

endproperty

B_STABLE: assert property (b_stable_p)

else begin

    assertion_fail_count++;

    $error(
        "[SVA_FAIL] B channel changed during stall"
    );

end


// ========================================
// 4. READ ADDRESS CHANNEL
// ========================================

property ar_stable_p;

    @(posedge aclk)
    disable iff (!aresetn)

    (arvalid && !arready)
    |=>
    (arvalid && $stable(araddr)
             && $stable(arprot));

endproperty

AR_STABLE: assert property (ar_stable_p)

else begin

    assertion_fail_count++;

    $error(
        "[SVA_FAIL] AR channel changed during stall"
    );

end


// ========================================
// 5. READ DATA CHANNEL
// ========================================

property r_stable_p;

    @(posedge aclk)
    disable iff (!aresetn)

    (rvalid && !rready)
    |=>
    (rvalid && $stable(rdata)
            && $stable(rresp));

endproperty

R_STABLE: assert property (r_stable_p)

else begin

    assertion_fail_count++;

    $error(
        "[SVA_FAIL] R channel changed during stall"
    );

end


// ========================================
// ASSERTION SUMMARY
// ========================================

final begin

    $display(
        "\n================================"
    );

    $display("ASSERTION SUMMARY");

    $display(
        "================================"
    );

    $display("Assertions defined : 5");

    $display(
        "Assertion failures : %0d",
        assertion_fail_count
    );

    if (assertion_fail_count == 0)

        $display(
            "RESULT: NO ASSERTION FAILURES"
        );

    else

        $display(
            "RESULT: ASSERTION FAILURES DETECTED"
        );

    $display(
        "================================"
    );

end

`endif
