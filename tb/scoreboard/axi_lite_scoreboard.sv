`ifndef AXI_LITE_SCOREBOARD_SV
`define AXI_LITE_SCOREBOARD_SV

class axi_lite_scoreboard extends uvm_scoreboard;

    `uvm_component_utils(axi_lite_scoreboard)

    uvm_analysis_imp #(
        axi_lite_item,
        axi_lite_scoreboard
    ) analysis_export;

    axi_lite_reference_model model;

    int unsigned pass_count;
    int unsigned fail_count;

    function new(
        string name = "axi_lite_scoreboard",
        uvm_component parent = null
    );

        super.new(name, parent);

        analysis_export = new(
            "analysis_export", this
        );

    endfunction

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        model =
            axi_lite_reference_model::type_id::create(
                "model"
            );

        pass_count = 0;
        fail_count = 0;

    endfunction

    function void write(axi_lite_item tr);

        logic [31:0] expected_data;
        logic [1:0] expected_resp;
        bit matched;

        model.predict(
            tr,
            expected_data,
            expected_resp
        );

        matched = (tr.resp === expected_resp);

        if (tr.op == AXI_READ)
            matched &= (tr.rdata === expected_data);

        if (matched) begin

            pass_count++;

            `uvm_info(
                "SCB_PASS",
                $sformatf(
                    "%s ADDR=%08h DATA=%08h RESP=%02b",
                    tr.op.name(),
                    tr.addr,
                    (tr.op == AXI_READ) ?
                        tr.rdata : tr.data,
                    tr.resp
                ),
                UVM_LOW
            )

        end else begin

            fail_count++;

            `uvm_error(
                "SCB_FAIL",
                $sformatf(
                    "%s ADDR=%08h EXPECTED_DATA=%08h ACTUAL_DATA=%08h EXPECTED_RESP=%02b ACTUAL_RESP=%02b",
                    tr.op.name(),
                    tr.addr,
                    expected_data,
                    tr.rdata,
                    expected_resp,
                    tr.resp
                )
            )

        end

    endfunction

    function void report_phase(uvm_phase phase);

        super.report_phase(phase);

        `uvm_info(
            "SCB_SUMMARY",
            $sformatf(
                "\n================================\nSCOREBOARD SUMMARY\n================================\nChecks passed : %0d\nChecks failed : %0d\nTotal checks  : %0d\n================================",
                pass_count,
                fail_count,
                pass_count + fail_count
            ),
            UVM_NONE
        )

        if (fail_count != 0) begin

            `uvm_error(
                "SCB_RESULT",
                "SCOREBOARD FAILED"
            )

        end else if (pass_count == 0) begin

            `uvm_error(
                "SCB_RESULT",
                "NO TRANSACTIONS CHECKED"
            )

        end else begin

            `uvm_info(
                "SCB_RESULT",
                "ALL SCOREBOARD CHECKS PASSED",
                UVM_NONE
            )

        end

    endfunction

endclass

`endif
