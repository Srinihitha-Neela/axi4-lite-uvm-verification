module tb_uvm_slave;

    timeunit 1ns;
    timeprecision 1ps;

    import uvm_pkg::*;
    import axi_lite_pkg::*;

    // Clock generation
    logic aclk = 1'b0;

    always #5 aclk = ~aclk;

    // Physical AXI interface
    axi_lite_if axi_if(aclk);

    // RTL slave DUT
    axi_lite_slave dut (

        .aclk          (aclk),
        .aresetn       (axi_if.aresetn),

        .s_axi_awaddr  (axi_if.awaddr),
        .s_axi_awprot  (axi_if.awprot),
        .s_axi_awvalid (axi_if.awvalid),
        .s_axi_awready (axi_if.awready),

        .s_axi_wdata   (axi_if.wdata),
        .s_axi_wstrb   (axi_if.wstrb),
        .s_axi_wvalid  (axi_if.wvalid),
        .s_axi_wready  (axi_if.wready),

        .s_axi_bresp   (axi_if.bresp),
        .s_axi_bvalid  (axi_if.bvalid),
        .s_axi_bready  (axi_if.bready),

        .s_axi_araddr  (axi_if.araddr),
        .s_axi_arprot  (axi_if.arprot),
        .s_axi_arvalid (axi_if.arvalid),
        .s_axi_arready (axi_if.arready),

        .s_axi_rdata   (axi_if.rdata),
        .s_axi_rresp   (axi_if.rresp),
        .s_axi_rvalid  (axi_if.rvalid),
        .s_axi_rready  (axi_if.rready),

        .status_i      (axi_if.status_i),
        .irq_set_i     (axi_if.irq_set_i)

    );

    // Reset generation
    initial begin

        axi_if.aresetn = 1'b0;

        repeat (5) @(negedge aclk);

        axi_if.aresetn = 1'b1;

    end

    // Waveform generation
    initial begin

        $dumpfile("axi_lite_uvm_slave.vcd");

        $dumpvars(0, tb_uvm_slave);

    end

    // Start UVM test
    initial begin

        uvm_config_db#(
            virtual axi_lite_if
        )::set(
            null,
            "uvm_test_top",
            "vif",
            axi_if
        );

        run_test("axi_lite_base_test");

    end

    // Global timeout
    initial begin

        #100000;

        $fatal(
            1,
            "TIMEOUT: UVM simulation did not complete"
        );

    end

endmodule
