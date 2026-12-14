`ifndef AXI_LITE_MONITOR_SV
`define AXI_LITE_MONITOR_SV

class axi_lite_monitor extends uvm_monitor;

    `uvm_component_utils(axi_lite_monitor)

    axi_lite_agent_config cfg;

    virtual axi_lite_if vif;

    // Analysis port for future scoreboard
    uvm_analysis_port #(axi_lite_item) ap;

    int unsigned write_count;
    int unsigned read_count;

    function new(
        string name = "axi_lite_monitor",
        uvm_component parent = null
    );

        super.new(name, parent);

        ap = new("ap", this);

    endfunction

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(
            axi_lite_agent_config
        )::get(this, "", "cfg", cfg)) begin

            `uvm_fatal(
                "MON_CFG",
                "Monitor configuration not found"
            )

        end

        vif = cfg.vif;

        if (vif == null) begin

            `uvm_fatal(
                "MON_VIF",
                "Monitor virtual interface is null"
            )

        end

    endfunction

    task run_phase(uvm_phase phase);

        axi_lite_item wr_tr;
        axi_lite_item rd_tr;

        bit aw_seen;
        bit w_seen;
        bit ar_seen;

        aw_seen = 0;
        w_seen  = 0;
        ar_seen = 0;

        write_count = 0;
        read_count  = 0;

        forever begin

            @(vif.mon_cb);

            if (vif.mon_cb.aresetn !== 1'b1) begin

                aw_seen = 0;
                w_seen  = 0;
                ar_seen = 0;

                wr_tr = null;
                rd_tr = null;

                continue;

            end

            // Write address handshake
            if (vif.mon_cb.awvalid &&
                vif.mon_cb.awready) begin

                if (aw_seen) begin

                    `uvm_error(
                        "AXI_MON",
                        "Duplicate AW handshake"
                    )

                end

                if (wr_tr == null) begin

                    wr_tr =
                        axi_lite_item::type_id::create(
                            "wr_tr"
                        );

                    wr_tr.op = AXI_WRITE;

                end

                wr_tr.addr = vif.mon_cb.awaddr;

                aw_seen = 1;

            end

            // Write data handshake
            if (vif.mon_cb.wvalid &&
                vif.mon_cb.wready) begin

                if (w_seen) begin

                    `uvm_error(
                        "AXI_MON",
                        "Duplicate W handshake"
                    )

                end

                if (wr_tr == null) begin

                    wr_tr =
                        axi_lite_item::type_id::create(
                            "wr_tr"
                        );

                    wr_tr.op = AXI_WRITE;

                end

                wr_tr.data = vif.mon_cb.wdata;
                wr_tr.strb = vif.mon_cb.wstrb;

                w_seen = 1;

            end

            // Write response handshake
            if (vif.mon_cb.bvalid &&
                vif.mon_cb.bready) begin

                if (!(aw_seen && w_seen)) begin

                    `uvm_error(
                        "AXI_MON",
                        "B response before AW and W"
                    )

                end else begin

                    wr_tr.resp  = vif.mon_cb.bresp;
                    wr_tr.rdata = 32'h0;

                    write_count++;

                    `uvm_info(
                        "AXI_MON",
                        $sformatf(
                            "WRITE #%0d ADDR=%08h DATA=%08h STRB=%04b RESP=%02b",
                            write_count,
                            wr_tr.addr,
                            wr_tr.data,
                            wr_tr.strb,
                            wr_tr.resp
                        ),
                        UVM_LOW
                    )

                    // Publish completed transaction
                    ap.write(wr_tr);

                end

                aw_seen = 0;
                w_seen  = 0;

                wr_tr = null;

            end

            // Read address handshake
            if (vif.mon_cb.arvalid &&
                vif.mon_cb.arready) begin

                if (ar_seen) begin

                    `uvm_error(
                        "AXI_MON",
                        "Duplicate AR handshake"
                    )

                end

                rd_tr =
                    axi_lite_item::type_id::create(
                        "rd_tr"
                    );

                rd_tr.op   = AXI_READ;
                rd_tr.addr = vif.mon_cb.araddr;

                ar_seen = 1;

            end

            // Read data handshake
            if (vif.mon_cb.rvalid &&
                vif.mon_cb.rready) begin

                if (!ar_seen) begin

                    `uvm_error(
                        "AXI_MON",
                        "R response before AR"
                    )

                end else begin

                    rd_tr.rdata = vif.mon_cb.rdata;
                    rd_tr.resp  = vif.mon_cb.rresp;

                    read_count++;

                    `uvm_info(
                        "AXI_MON",
                        $sformatf(
                            "READ #%0d ADDR=%08h DATA=%08h RESP=%02b",
                            read_count,
                            rd_tr.addr,
                            rd_tr.rdata,
                            rd_tr.resp
                        ),
                        UVM_LOW
                    )

                    // Publish completed transaction
                    ap.write(rd_tr);

                end

                ar_seen = 0;

                rd_tr = null;

            end

        end

    endtask

    function void report_phase(uvm_phase phase);

        super.report_phase(phase);

        `uvm_info(
            "MON_SUMMARY",
            $sformatf(
                "Observed writes=%0d reads=%0d total=%0d",
                write_count,
                read_count,
                write_count + read_count
            ),
            UVM_NONE
        )

    endfunction

endclass

`endif
