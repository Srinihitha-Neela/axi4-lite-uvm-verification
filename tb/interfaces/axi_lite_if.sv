`ifndef AXI_LITE_IF_SV
`define AXI_LITE_IF_SV

interface axi_lite_if(input logic aclk);

    logic aresetn;

    logic [31:0] awaddr;
    logic [2:0] awprot;
    logic awvalid;
    logic awready;

    logic [31:0] wdata;
    logic [3:0] wstrb;
    logic wvalid;
    logic wready;

    logic [1:0] bresp;
    logic bvalid;
    logic bready;

    logic [31:0] araddr;
    logic [2:0] arprot;
    logic arvalid;
    logic arready;

    logic [31:0] rdata;
    logic [1:0] rresp;
    logic rvalid;
    logic rready;

    logic [31:0] status_i;
    logic [31:0] irq_set_i;


    // Master driver clocking block

    clocking drv_cb @(negedge aclk);

        default input #1step output #0;

        output awaddr, awprot, awvalid;
        output wdata, wstrb, wvalid;
        output bready;
        output araddr, arprot, arvalid;
        output rready;
        output status_i, irq_set_i;

    endclocking


    // Reactive slave clocking block

    clocking slv_cb @(negedge aclk);

        default input #1step output #0;

        output awready;
        output wready;
        output bvalid, bresp;
        output arready;
        output rvalid, rdata, rresp;

    endclocking


    // Monitor clocking block

    clocking mon_cb @(posedge aclk);

        default input #1step output #0;

        input aresetn;

        input awaddr, awprot;
        input awvalid, awready;

        input wdata, wstrb;
        input wvalid, wready;

        input bresp, bvalid, bready;

        input araddr, arprot;
        input arvalid, arready;

        input rdata, rresp;
        input rvalid, rready;

        input status_i, irq_set_i;

    endclocking


    // Day 5: Protocol assertions

    `include "axi_lite_assertions.sv"


endinterface

`endif
