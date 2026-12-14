`ifndef AXI_LITE_COVERAGE_SV
`define AXI_LITE_COVERAGE_SV

class axi_lite_coverage
    extends uvm_subscriber #(axi_lite_item);

    `uvm_component_utils(axi_lite_coverage)

    axi_lite_item tr;

    int unsigned sample_count;


    // ====================================
    // FUNCTIONAL COVERAGE
    // ====================================

    covergroup axi_cg;

        option.per_instance = 1;


        // 1. Operation coverage

        cp_operation: coverpoint tr.op {

            bins read_op  = {AXI_READ};

            bins write_op = {AXI_WRITE};

        }


        // 2. Register address coverage

        cp_address: coverpoint tr.addr {

            bins ctrl       = {32'h00};

            bins status     = {32'h04};

            bins int_status = {32'h08};

            bins int_enable = {32'h0C};

            bins data0      = {32'h10};

            bins data1      = {32'h14};

            bins version    = {32'h18};

            bins scratch    = {32'h1C};

            bins invalid_addr = default;

        }


        // 3. Response coverage

        cp_response: coverpoint tr.resp {

            bins okay   = {2'b00};

            bins slverr = {2'b10};

            bins decerr = {2'b11};

        }


        // 4. Write strobe coverage
        // Sample only during writes

        cp_wstrb: coverpoint tr.strb
            iff (tr.op == AXI_WRITE) {

            bins zero_strobe = {4'h0};

            bins full_strobe = {4'hF};

            bins partial_strobe = {
                [4'h1:4'hE]
            };

        }

    endgroup


    // ====================================
    // CONSTRUCTOR
    // ====================================

    function new(
        string name = "axi_lite_coverage",
        uvm_component parent = null
    );

        super.new(name, parent);

        axi_cg = new();

        sample_count = 0;

    endfunction


    // ====================================
    // RECEIVE MONITOR TRANSACTION
    // ====================================

    function void write(axi_lite_item t);

        tr = t;

        axi_cg.sample();

        sample_count++;

    endfunction


    // ====================================
    // COVERAGE REPORT
    // ====================================

    function void report_phase(uvm_phase phase);

        super.report_phase(phase);

        `uvm_info(
            "COV_SUMMARY",
            $sformatf(
                "\n================================\nFUNCTIONAL COVERAGE SUMMARY\n================================\nTransactions sampled : %0d\nOperation coverage   : %0.2f%%\nAddress coverage     : %0.2f%%\nResponse coverage    : %0.2f%%\nWSTRB coverage       : %0.2f%%\nOverall coverage     : %0.2f%%\n================================",
                sample_count,
                axi_cg.cp_operation.get_inst_coverage(),
                axi_cg.cp_address.get_inst_coverage(),
                axi_cg.cp_response.get_inst_coverage(),
                axi_cg.cp_wstrb.get_inst_coverage(),
                axi_cg.get_inst_coverage()
            ),
            UVM_NONE
        )

    endfunction

endclass

`endif
