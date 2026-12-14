`ifndef AXI_LITE_PKG_SV
`define AXI_LITE_PKG_SV

package axi_lite_pkg;

    import uvm_pkg::*;

    `include "uvm_macros.svh"

    `include "axi_lite_item.sv"

    `include "axi_lite_agent_config.sv"

    `include "axi_lite_sequencer.sv"

    `include "axi_lite_driver.sv"

    `include "axi_lite_monitor.sv"

    `include "axi_lite_master_agent.sv"

    `include "axi_lite_reference_model.sv"

    `include "axi_lite_scoreboard.sv"

    `include "axi_lite_slave_driver.sv"

    `include "axi_lite_slave_agent.sv"

    `include "axi_lite_cmd_driver.sv"

    `include "axi_lite_cmd_agent.sv"

    // Day 5: Functional coverage

    `include "axi_lite_coverage.sv"

    `include "axi_lite_env.sv"

    `include "axi_lite_base_seq.sv"

    `include "axi_lite_hw_seq.sv"

    `include "axi_lite_base_test.sv"

    `include "axi_lite_master_test.sv"

endpackage

`endif
