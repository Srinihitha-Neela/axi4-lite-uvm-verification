`ifndef AXI_LITE_REFERENCE_MODEL_SV
`define AXI_LITE_REFERENCE_MODEL_SV

class axi_lite_reference_model extends uvm_object;

    `uvm_object_utils(axi_lite_reference_model)

    bit [31:0] registers [8];

    function new(
        string name = "axi_lite_reference_model"
    );
        super.new(name);
        reset();
    endfunction

    function void reset();

        foreach (registers[i])
            registers[i] = 32'h0;

        registers[6] = 32'h0001_0000;

    endfunction

    function void hardware_update(
        bit [31:0] status,
        bit [31:0] irq
    );

        registers[1] = status;
        registers[2] |= irq;

    endfunction

    function void predict(
        input axi_lite_item tr,
        output logic [31:0] expected_data,
        output logic [1:0] expected_resp
    );

        int unsigned index;
        bit [31:0] old_value;

        expected_data = 32'h0;
        expected_resp = 2'b00;

        // Address decoding
        if ((tr.addr > 32'h1C) ||
            (tr.addr[1:0] != 2'b00)) begin

            expected_resp = 2'b11;
            return;

        end

        index = tr.addr >> 2;

        if (tr.op == AXI_READ) begin

            expected_data = registers[index];

        end else begin

            // STATUS and VERSION are read-only
            if ((index == 1) || (index == 6)) begin

                expected_resp = 2'b10;
                return;

            end

            old_value = registers[index];

            // Process enabled bytes independently
            for (int b = 0; b < 4; b++) begin

                if (tr.strb[b]) begin

                    if (index == 2) begin

                        // W1C behavior
                        old_value[b*8 +: 8] =
                            old_value[b*8 +: 8] &
                            ~tr.data[b*8 +: 8];

                    end else begin

                        old_value[b*8 +: 8] =
                            tr.data[b*8 +: 8];

                    end

                end

            end

            // CTRL contains only four writable bits
            if (index == 0)
                old_value &= 32'h0000_000F;

            registers[index] = old_value;

        end

    endfunction

endclass

`endif
