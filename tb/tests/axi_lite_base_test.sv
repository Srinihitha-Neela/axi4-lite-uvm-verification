`ifndef AXI_LITE_BASE_TEST_SV
`define AXI_LITE_BASE_TEST_SV

class axi_lite_base_test extends uvm_test;

    `uvm_component_utils(axi_lite_base_test)

    axi_lite_env env;

    axi_lite_agent_config cfg;

    virtual axi_lite_if vif;

    function new(
        string name = "axi_lite_base_test",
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
                "TEST_VIF",
                "Virtual interface not found"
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
            "env.master_agent",
            "cfg",
            cfg
        );

        uvm_config_db#(bit)::set(
            this,
            "env",
            "verify_master",
            0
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

    // Inject hardware inputs between transactions
    task inject_hardware(
        bit [31:0] status,
        bit [31:0] irq
    );

        @(vif.drv_cb);

        vif.drv_cb.status_i  <= status;
        vif.drv_cb.irq_set_i <= irq;

        @(vif.mon_cb);

        env.scoreboard.model.hardware_update(
            status, irq
        );

        @(vif.drv_cb);

        vif.drv_cb.irq_set_i <= 32'h0;

    endtask

    task run_phase(uvm_phase phase);

        axi_lite_base_seq seq;

        phase.raise_objection(this);

        seq =
            axi_lite_base_seq::type_id::create(
                "seq"
            );

        // Original Stage 3 directed sequence
        seq.start(env.master_agent.seqr);

        // Additional hardware tests
        `uvm_info(
            "TEST",
            "HARDWARE STATUS AND W1C TESTS",
            UVM_NONE
        )

        inject_hardware(
            32'h0000_00A5,
            32'h0000_00FF
        );

        // Use a dedicated sequence for extra checks
        begin

            axi_lite_hw_seq hw_seq;

            hw_seq =
                axi_lite_hw_seq::type_id::create(
                    "hw_seq"
                );

            hw_seq.start(env.master_agent.seqr);

            if ((hw_seq.pass_count != 9) ||
                (hw_seq.fail_count != 0)) begin

                `uvm_error(
                    "HW_COUNT",
                    "Hardware checks failed"
                )

            end

        end

        if ((env.master_agent.mon.write_count != 23) ||
            (env.master_agent.mon.read_count != 32)) begin

            `uvm_error(
                "MON_COUNT",
                $sformatf(
                    "Expected 23 writes and 32 reads, observed %0d writes and %0d reads",
                    env.master_agent.mon.write_count,
                    env.master_agent.mon.read_count
                )
            )

        end else begin

            `uvm_info(
                "MON_COUNT",
                "Monitor transaction counts matched",
                UVM_NONE
            )

        end

        if ((env.scoreboard.pass_count != 55) ||
            (env.scoreboard.fail_count != 0)) begin

            `uvm_error(
                "SCB_COUNT",
                "Expected 55 successful scoreboard checks"
            )

        end

        phase.drop_objection(this);

    endtask

endclass

`endif
