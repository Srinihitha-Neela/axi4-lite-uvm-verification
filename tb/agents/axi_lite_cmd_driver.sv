`ifndef AXI_LITE_CMD_DRIVER_SV
`define AXI_LITE_CMD_DRIVER_SV

class axi_lite_cmd_driver
    extends uvm_driver #(axi_lite_item);

    `uvm_component_utils(axi_lite_cmd_driver)

    virtual axi_lite_cmd_if vif;

    uvm_tlm_analysis_fifo #(axi_lite_item) observed_fifo;

    int unsigned command_pass_count;

    function new(
        string name = "axi_lite_cmd_driver",
        uvm_component parent = null
    );

        super.new(name, parent);

        observed_fifo = new(
            "observed_fifo", this
        );

    endfunction

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(
            virtual axi_lite_cmd_if
        )::get(this, "", "cmd_vif", vif)) begin

            `uvm_fatal(
                "CMD_VIF",
                "Command interface not found"
            )

        end

    endfunction

    task run_phase(uvm_phase phase);

        axi_lite_item req_item;
        axi_lite_item rsp_item;
        axi_lite_item observed;

        bit matched;

        command_pass_count = 0;

        @(vif.drv_cb);

        vif.drv_cb.cmd_valid <= 1'b0;
        vif.drv_cb.cmd_write <= 1'b0;
        vif.drv_cb.cmd_addr  <= 32'h0;
        vif.drv_cb.cmd_wdata <= 32'h0;
        vif.drv_cb.cmd_wstrb <= 4'h0;

        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.aresetn !== 1'b1
        );

        forever begin

            seq_item_port.get_next_item(req_item);

            rsp_item =
                axi_lite_item::type_id::create(
                    "rsp_item"
                );

            rsp_item.copy(req_item);
            rsp_item.set_id_info(req_item);

            @(vif.drv_cb);

            vif.drv_cb.cmd_valid <= 1'b1;

            vif.drv_cb.cmd_write <=
                (req_item.op == AXI_WRITE);

            vif.drv_cb.cmd_addr <= req_item.addr;

            vif.drv_cb.cmd_wdata <= req_item.data;

            vif.drv_cb.cmd_wstrb <= req_item.strb;

            // Wait for command acceptance
            do begin

                @(vif.mon_cb);

            end while (
                vif.mon_cb.cmd_ready !== 1'b1
            );

            @(vif.drv_cb);

            vif.drv_cb.cmd_valid <= 1'b0;

            // Wait for master response
            do begin

                @(vif.mon_cb);

            end while (
                vif.mon_cb.rsp_valid !== 1'b1
            );

            rsp_item.resp = vif.mon_cb.rsp_resp;

            rsp_item.rdata = vif.mon_cb.rsp_rdata;

            // Get independently observed AXI transaction
            observed_fifo.get(observed);

            matched =
                (observed.op == req_item.op) &&
                (observed.addr === req_item.addr) &&
                (observed.resp === rsp_item.resp);

            if (req_item.op == AXI_WRITE) begin

                matched &=
                    (observed.data === req_item.data) &&
                    (observed.strb === req_item.strb);

            end else begin

                matched &=
                    (observed.rdata === rsp_item.rdata);

            end

            if (matched) begin

                command_pass_count++;

                `uvm_info(
                    "CMD_PASS",
                    $sformatf(
                        "Command matches AXI transaction: %s ADDR=%08h",
                        req_item.op.name(),
                        req_item.addr
                    ),
                    UVM_LOW
                )

            end else begin

                `uvm_error(
                    "CMD_FAIL",
                    "Command and AXI transaction mismatch"
                )

            end

            seq_item_port.item_done(rsp_item);

        end

    endtask

    function void report_phase(uvm_phase phase);

        super.report_phase(phase);

        `uvm_info(
            "CMD_SUMMARY",
            $sformatf(
                "Command-to-AXI checks passed=%0d",
                command_pass_count
            ),
            UVM_NONE
        )

    endfunction

endclass

`endif
