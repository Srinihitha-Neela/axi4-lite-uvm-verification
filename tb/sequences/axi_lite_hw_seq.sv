`ifndef AXI_LITE_HW_SEQ_SV
`define AXI_LITE_HW_SEQ_SV

class axi_lite_hw_seq extends axi_lite_base_seq;

    `uvm_object_utils(axi_lite_hw_seq)

    function new(
        string name = "axi_lite_hw_seq"
    );

        super.new(name);

    endfunction

    task body();

        pass_count = 0;
        fail_count = 0;

        check_read(
            "Hardware STATUS",
            32'h04,
            32'h0000_00A5,
            2'b00
        );

        check_read(
            "Hardware interrupt bits",
            32'h08,
            32'h0000_00FF,
            2'b00
        );

        check_write(
            "W1C clear selected bits",
            32'h08,
            32'h0000_0005,
            4'b1111,
            2'b00
        );

        check_read(
            "W1C result",
            32'h08,
            32'h0000_00FA,
            2'b00
        );

        check_write(
            "W1C write zero",
            32'h08,
            32'h0000_0000,
            4'b1111,
            2'b00
        );

        check_read(
            "W1C zero preserves bits",
            32'h08,
            32'h0000_00FA,
            2'b00
        );

        check_write(
            "W1C disabled byte",
            32'h08,
            32'hFFFF_FFFF,
            4'b0010,
            2'b00
        );

        check_write(
            "W1C clear remaining bits",
            32'h08,
            32'hFFFF_FFFF,
            4'b0001,
            2'b00
        );

        check_read(
            "All interrupt bits cleared",
            32'h08,
            32'h0000_0000,
            2'b00
        );

        `uvm_info(
            "HW_SUMMARY",
            $sformatf(
                "Hardware checks passed=%0d failed=%0d",
                pass_count,
                fail_count
            ),
            UVM_NONE
        )

    endtask

endclass

`endif
