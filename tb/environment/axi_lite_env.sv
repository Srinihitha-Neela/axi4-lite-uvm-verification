`ifndef AXI_LITE_ENV_SV
`define AXI_LITE_ENV_SV

class axi_lite_env extends uvm_env;

    `uvm_component_utils(axi_lite_env)

    axi_lite_master_agent master_agent;

    axi_lite_slave_agent slave_agent;

    axi_lite_cmd_agent cmd_agent;

    axi_lite_scoreboard scoreboard;

    // Day 5: Coverage component

    axi_lite_coverage cov;

    bit verify_master = 0;


    function new(
        string name = "axi_lite_env",
        uvm_component parent = null
    );

        super.new(name, parent);

    endfunction


    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        void'(uvm_config_db#(bit)::get(
            this,
            "",
            "verify_master",
            verify_master
        ));


        // Create scoreboard

        scoreboard =
            axi_lite_scoreboard::type_id::create(
                "scoreboard", this
            );


        // Create functional coverage

        cov =
            axi_lite_coverage::type_id::create(
                "cov", this
            );


        if (verify_master) begin

            // Configuration B

            slave_agent =
                axi_lite_slave_agent::type_id::create(
                    "slave_agent", this
                );

            cmd_agent =
                axi_lite_cmd_agent::type_id::create(
                    "cmd_agent", this
                );

        end else begin

            // Configuration A

            master_agent =
                axi_lite_master_agent::type_id::create(
                    "master_agent", this
                );

        end

    endfunction


    function void connect_phase(uvm_phase phase);

        super.connect_phase(phase);

        if (verify_master) begin

            // Configuration B: RTL master

            slave_agent.mon.ap.connect(
                scoreboard.analysis_export
            );

            slave_agent.mon.ap.connect(
                cmd_agent.drv.observed_fifo.analysis_export
            );

            // Connect coverage

            slave_agent.mon.ap.connect(
                cov.analysis_export
            );

        end else begin

            // Configuration A: RTL slave

            master_agent.mon.ap.connect(
                scoreboard.analysis_export
            );

            // Connect coverage

            master_agent.mon.ap.connect(
                cov.analysis_export
            );

        end

    endfunction

endclass

`endif
