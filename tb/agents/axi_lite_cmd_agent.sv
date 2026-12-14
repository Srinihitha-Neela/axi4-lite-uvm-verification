`ifndef AXI_LITE_CMD_AGENT_SV
`define AXI_LITE_CMD_AGENT_SV

class axi_lite_cmd_agent extends uvm_agent;

    `uvm_component_utils(axi_lite_cmd_agent)

    axi_lite_cmd_driver drv;

    axi_lite_sequencer seqr;

    function new(
        string name = "axi_lite_cmd_agent",
        uvm_component parent = null
    );

        super.new(name, parent);

    endfunction

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        drv = axi_lite_cmd_driver::type_id::create(
            "drv", this
        );

        seqr = axi_lite_sequencer::type_id::create(
            "seqr", this
        );

    endfunction

    function void connect_phase(uvm_phase phase);

        super.connect_phase(phase);

        drv.seq_item_port.connect(
            seqr.seq_item_export
        );

    endfunction

endclass

`endif
