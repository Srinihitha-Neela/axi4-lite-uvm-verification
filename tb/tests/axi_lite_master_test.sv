`ifndef AXI_LITE_MASTER_TEST_SV
`define AXI_LITE_MASTER_TEST_SV

class axi_lite_master_test extends uvm_test;

    `uvm_component_utils(axi_lite_master_test)

    axi_lite_env env;

    axi_lite_agent_config cfg;

    virtual axi_lite_if vif;

    virtual axi_lite_cmd_if cmd_vif;

    function new(
        string name = "axi_lite_master_test",
        uvm_component parent = null
    );

        super.new(name, parent);

    endfunction

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(
            virtual axi_lite_if
        )::get(this, "", "vif", vif)) begin

            `uvm_fatal(
                "MASTER_TEST",
                "AXI interface not found"
            )

        end

        if (!uvm_config_db#(
            virtual axi_lite_cmd_if
        )::get(this, "", "cmd_vif", cmd_vif)) begin

            `uvm_fatal(
                "MASTER_TEST",
                "Command interface not found"
            )

        end

        cfg =
            axi_lite_agent_config::type_id::create(
                "cfg"
            );

        cfg.vif = vif;
        cfg.is_active = UVM_ACTIVE;

        uvm_config_db#(
            axi_lite_agent_config
        )::set(
            this,
            "env.slave_agent",
            "cfg",
            cfg
        );

        uvm_config_db#(
            virtual axi_lite_cmd_if
        )::set(
            this,
            "env.cmd_agent.drv",
            "cmd_vif",
            cmd_vif
        );

        uvm_config_db#(bit)::set(
            this,
            "env",
            "verify_master",
            1
        );

        env = axi_lite_env::type_id::create(
            "env", this
        );

    endfunction

    function void end_of_elaboration_phase(
        uvm_phase phase
    );

        super.end_of_elaboration_phase(phase);

        uvm_top.print_topology();

    endfunction

    task run_phase(uvm_phase phase);

        axi_lite_base_seq seq;

        phase.raise_objection(this);

        seq =
            axi_lite_base_seq::type_id::create(
                "seq"
            );

        seq.start(env.cmd_agent.seqr);

        if ((env.slave_agent.mon.write_count != 19) ||
            (env.slave_agent.mon.read_count != 27)) begin

            `uvm_error(
                "MON_COUNT",
                "Master verification transaction count mismatch"
            )

        end else begin

            `uvm_info(
                "MON_COUNT",
                "Monitor transaction counts matched",
                UVM_NONE
            )

        end

        if ((env.scoreboard.pass_count != 46) ||
            (env.scoreboard.fail_count != 0)) begin

            `uvm_error(
                "SCB_COUNT",
                "Expected 46 successful scoreboard checks"
            )

        end

        if (env.cmd_agent.drv.command_pass_count != 46) begin

            `uvm_error(
                "CMD_COUNT",
                "Expected 46 successful command checks"
            )

        end

        phase.drop_objection(this);

    endtask

endclass

`endif
