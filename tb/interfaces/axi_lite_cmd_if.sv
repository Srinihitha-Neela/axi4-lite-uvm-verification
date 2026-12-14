`ifndef AXI_LITE_CMD_IF_SV
`define AXI_LITE_CMD_IF_SV

interface axi_lite_cmd_if(input logic aclk);

    logic aresetn;

    logic cmd_valid;
    logic cmd_ready;
    logic cmd_write;

    logic [31:0] cmd_addr;
    logic [31:0] cmd_wdata;
    logic [3:0] cmd_wstrb;

    logic rsp_valid;
    logic [31:0] rsp_rdata;
    logic [1:0] rsp_resp;

    clocking drv_cb @(negedge aclk);

        default input #1step output #0;

        output cmd_valid;
        output cmd_write;
        output cmd_addr;
        output cmd_wdata;
        output cmd_wstrb;

    endclocking

    clocking mon_cb @(posedge aclk);

        default input #1step output #0;

        input aresetn;

        input cmd_valid;
        input cmd_ready;
        input cmd_write;
        input cmd_addr;
        input cmd_wdata;
        input cmd_wstrb;

        input rsp_valid;
        input rsp_rdata;
        input rsp_resp;

    endclocking

endinterface

`endif
