`ifndef AXI_LITE_MASTER_AGENT_SV
`define AXI_LITE_MASTER_AGENT_SV

class axi_lite_master_agent extends uvm_agent;

    `uvm_component_utils(axi_lite_master_agent)

    axi_lite_agent_config cfg;

    axi_lite_driver    drv;
    axi_lite_monitor   mon;
    axi_lite_sequencer seqr;

    function new(
        string name = "axi_lite_master_agent",
        uvm_component parent = null
    );

        super.new(name, parent);

    endfunction

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(
            axi_lite_agent_config
        )::get(this, "", "cfg", cfg)) begin

            `uvm_fatal(
                "AGENT_CFG",
                "Agent configuration not found"
            )

        end

        // Monitor is always created
        uvm_config_db#(
            axi_lite_agent_config
        )::set(this, "mon", "cfg", cfg);

        mon = axi_lite_monitor::type_id::create(
            "mon", this
        );

        // Driver and sequencer only in active mode
        if (cfg.is_active == UVM_ACTIVE) begin

            uvm_config_db#(
                axi_lite_agent_config
            )::set(this, "drv", "cfg", cfg);

            drv = axi_lite_driver::type_id::create(
                "drv", this
            );

            seqr =
                axi_lite_sequencer::type_id::create(
                    "seqr", this
                );

        end

    endfunction

    function void connect_phase(uvm_phase phase);

        super.connect_phase(phase);

        if (cfg.is_active == UVM_ACTIVE) begin

            drv.seq_item_port.connect(
                seqr.seq_item_export
            );

        end

    endfunction

    virtual function uvm_active_passive_enum
        get_is_active();

        if (cfg != null)
            return cfg.is_active;

        return super.get_is_active();

    endfunction

endclass

`endif
