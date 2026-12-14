`ifndef AXI_LITE_DRIVER_SV
`define AXI_LITE_DRIVER_SV

class axi_lite_driver
    extends uvm_driver #(axi_lite_item);

    `uvm_component_utils(axi_lite_driver)

    axi_lite_agent_config cfg;

    virtual axi_lite_if vif;

    function new(
        string name = "axi_lite_driver",
        uvm_component parent = null
    );

        super.new(name, parent);

    endfunction

    // Retrieve configuration
    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(
            axi_lite_agent_config
        )::get(this, "", "cfg", cfg)) begin

            `uvm_fatal(
                "DRV_CFG",
                "Driver configuration not found"
            )

        end

        vif = cfg.vif;

        if (vif == null) begin

            `uvm_fatal(
                "DRV_VIF",
                "Driver virtual interface is null"
            )

        end

    endfunction

    // Initialize master signals
    task initialize_signals();

        @(vif.drv_cb);

        vif.drv_cb.awaddr  <= 32'h0;
        vif.drv_cb.awprot  <= 3'b000;
        vif.drv_cb.awvalid <= 1'b0;

        vif.drv_cb.wdata   <= 32'h0;
        vif.drv_cb.wstrb   <= 4'b0000;
        vif.drv_cb.wvalid  <= 1'b0;

        vif.drv_cb.bready  <= 1'b0;

        vif.drv_cb.araddr  <= 32'h0;
        vif.drv_cb.arprot  <= 3'b000;
        vif.drv_cb.arvalid <= 1'b0;

        vif.drv_cb.rready  <= 1'b0;

        vif.drv_cb.status_i  <= 32'h0;
        vif.drv_cb.irq_set_i <= 32'h0;

    endtask

    // Main driver operation
    task run_phase(uvm_phase phase);

        axi_lite_item req_item;
        axi_lite_item rsp_item;

        initialize_signals();

        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.aresetn !== 1'b1
        );

        forever begin

            // Receive transaction from sequencer
            seq_item_port.get_next_item(req_item);

            // Create separate response object
            rsp_item = axi_lite_item::type_id::create(
                "rsp_item"
            );

            rsp_item.copy(req_item);

            rsp_item.set_id_info(req_item);

            if (req_item.op == AXI_WRITE) begin

                drive_write(req_item, rsp_item);

            end else begin

                drive_read(req_item, rsp_item);

            end

            // Complete request and return response
            seq_item_port.item_done(rsp_item);

        end

    endtask

    // Write address channel
    task drive_aw(axi_lite_item tr);

        repeat (tr.aw_delay)
            @(vif.drv_cb);

        @(vif.drv_cb);

        vif.drv_cb.awaddr  <= tr.addr;
        vif.drv_cb.awprot  <= 3'b000;
        vif.drv_cb.awvalid <= 1'b1;

        // Wait for AW handshake
        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.awready !== 1'b1
        );

        @(vif.drv_cb);

        vif.drv_cb.awvalid <= 1'b0;

    endtask

    // Write data channel
    task drive_w(axi_lite_item tr);

        repeat (tr.w_delay)
            @(vif.drv_cb);

        @(vif.drv_cb);

        vif.drv_cb.wdata  <= tr.data;
        vif.drv_cb.wstrb  <= tr.strb;
        vif.drv_cb.wvalid <= 1'b1;

        // Wait for W handshake
        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.wready !== 1'b1
        );

        @(vif.drv_cb);

        vif.drv_cb.wvalid <= 1'b0;

    endtask

    // Complete AXI write transaction
    task drive_write(
        axi_lite_item tr,
        axi_lite_item response
    );

        // AW and W are independent channels
        fork

            drive_aw(tr);

            drive_w(tr);

        join

        // Apply write response backpressure
        repeat (tr.bready_delay)
            @(vif.drv_cb);

        @(vif.drv_cb);

        vif.drv_cb.bready <= 1'b1;

        // Wait for B handshake
        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.bvalid !== 1'b1
        );

        response.resp  = vif.mon_cb.bresp;
        response.rdata = 32'h0000_0000;

        @(vif.drv_cb);

        vif.drv_cb.bready <= 1'b0;

        `uvm_info(
            "AXI_DRV",
            $sformatf(
                "WRITE ADDR=%08h DATA=%08h STRB=%04b RESP=%02b",
                tr.addr,
                tr.data,
                tr.strb,
                response.resp
            ),
            UVM_MEDIUM
        )

    endtask

    // Complete AXI read transaction
    task drive_read(
        axi_lite_item tr,
        axi_lite_item response
    );

        repeat (tr.ar_delay)
            @(vif.drv_cb);

        @(vif.drv_cb);

        vif.drv_cb.araddr  <= tr.addr;
        vif.drv_cb.arprot  <= 3'b000;
        vif.drv_cb.arvalid <= 1'b1;

        // Wait for AR handshake
        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.arready !== 1'b1
        );

        @(vif.drv_cb);

        vif.drv_cb.arvalid <= 1'b0;

        // Apply read response backpressure
        repeat (tr.rready_delay)
            @(vif.drv_cb);

        @(vif.drv_cb);

        vif.drv_cb.rready <= 1'b1;

        // Wait for R handshake
        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.rvalid !== 1'b1
        );

        response.rdata = vif.mon_cb.rdata;
        response.resp  = vif.mon_cb.rresp;

        @(vif.drv_cb);

        vif.drv_cb.rready <= 1'b0;

        `uvm_info(
            "AXI_DRV",
            $sformatf(
                "READ ADDR=%08h DATA=%08h RESP=%02b",
                tr.addr,
                response.rdata,
                response.resp
            ),
            UVM_MEDIUM
        )

    endtask

endclass

`endif
