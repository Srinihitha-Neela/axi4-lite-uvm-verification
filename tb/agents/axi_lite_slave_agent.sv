`ifndef AXI_LITE_SLAVE_AGENT_SV
`define AXI_LITE_SLAVE_AGENT_SV

class axi_lite_slave_agent extends uvm_agent;

    `uvm_component_utils(axi_lite_slave_agent)

    axi_lite_agent_config cfg;

    axi_lite_slave_driver drv;

    axi_lite_monitor mon;

    function new(
        string name = "axi_lite_slave_agent",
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
                "SLV_AGENT_CFG",
                "Slave agent configuration not found"
            )

        end

        uvm_config_db#(
            axi_lite_agent_config
        )::set(this, "mon", "cfg", cfg);

        mon = axi_lite_monitor::type_id::create(
            "mon", this
        );

        if (cfg.is_active == UVM_ACTIVE) begin

            uvm_config_db#(
                axi_lite_agent_config
            )::set(this, "drv", "cfg", cfg);

            drv =
                axi_lite_slave_driver::type_id::create(
                    "drv", this
                );

        end

    endfunction

endclass

`endif
