module tb_uvm_master;

    timeunit 1ns;
    timeprecision 1ps;

    import uvm_pkg::*;
    import axi_lite_pkg::*;

    logic aclk = 1'b0;

    always #5 aclk = ~aclk;

    axi_lite_if axi_if(aclk);

    axi_lite_cmd_if cmd_if(aclk);

    assign cmd_if.aresetn = axi_if.aresetn;

    assign axi_if.status_i  = 32'h0;
    assign axi_if.irq_set_i = 32'h0;

    axi_lite_master dut (

        .aclk          (aclk),
        .aresetn       (axi_if.aresetn),

        .cmd_valid     (cmd_if.cmd_valid),
        .cmd_ready     (cmd_if.cmd_ready),
        .cmd_write     (cmd_if.cmd_write),

        .cmd_addr      (cmd_if.cmd_addr),
        .cmd_wdata     (cmd_if.cmd_wdata),
        .cmd_wstrb     (cmd_if.cmd_wstrb),

        .rsp_valid     (cmd_if.rsp_valid),
        .rsp_rdata     (cmd_if.rsp_rdata),
        .rsp_resp      (cmd_if.rsp_resp),

        .m_axi_awaddr  (axi_if.awaddr),
        .m_axi_awprot  (axi_if.awprot),
        .m_axi_awvalid (axi_if.awvalid),
        .m_axi_awready (axi_if.awready),

        .m_axi_wdata   (axi_if.wdata),
        .m_axi_wstrb   (axi_if.wstrb),
        .m_axi_wvalid  (axi_if.wvalid),
        .m_axi_wready  (axi_if.wready),

        .m_axi_bresp   (axi_if.bresp),
        .m_axi_bvalid  (axi_if.bvalid),
        .m_axi_bready  (axi_if.bready),

        .m_axi_araddr  (axi_if.araddr),
        .m_axi_arprot  (axi_if.arprot),
        .m_axi_arvalid (axi_if.arvalid),
        .m_axi_arready (axi_if.arready),

        .m_axi_rdata   (axi_if.rdata),
        .m_axi_rresp   (axi_if.rresp),
        .m_axi_rvalid  (axi_if.rvalid),
        .m_axi_rready  (axi_if.rready)

    );

    initial begin

        axi_if.aresetn = 1'b0;

        repeat (5) @(negedge aclk);

        axi_if.aresetn = 1'b1;

    end

    initial begin

        $dumpfile("axi_lite_uvm_master.vcd");

        $dumpvars(0, tb_uvm_master);

    end

    initial begin

        uvm_config_db#(
            virtual axi_lite_if
        )::set(
            null,
            "uvm_test_top",
            "vif",
            axi_if
        );

        uvm_config_db#(
            virtual axi_lite_cmd_if
        )::set(
            null,
            "uvm_test_top",
            "cmd_vif",
            cmd_if
        );

        run_test("axi_lite_master_test");

    end

    initial begin

        #100000;

        $fatal(
            1,
            "TIMEOUT: Master UVM verification"
        );

    end

endmodule
