`ifndef AXI_LITE_ITEM_SV
`define AXI_LITE_ITEM_SV

typedef enum {
    AXI_READ,
    AXI_WRITE
} axi_op_e;

class axi_lite_item extends uvm_sequence_item;

    // Transaction inputs
    rand axi_op_e     op;
    rand bit [31:0]   addr;
    rand bit [31:0]   data;
    rand bit [3:0]    strb;

    // Channel delays
    rand int unsigned aw_delay;
    rand int unsigned w_delay;
    rand int unsigned ar_delay;
    rand int unsigned bready_delay;
    rand int unsigned rready_delay;

    // Transaction outputs
    logic [31:0] rdata;
    logic [1:0]  resp;

    // Default legal address constraint
    constraint c_addr {

        addr inside {
            32'h00,
            32'h04,
            32'h08,
            32'h0C,
            32'h10,
            32'h14,
            32'h18,
            32'h1C
        };

    }

    // Bounded channel delays
    constraint c_delays {

        aw_delay     inside {[0:5]};
        w_delay      inside {[0:5]};
        ar_delay     inside {[0:5]};
        bready_delay inside {[0:5]};
        rready_delay inside {[0:5]};

    }

    // Factory registration and field automation
    `uvm_object_utils_begin(axi_lite_item)

        `uvm_field_enum(axi_op_e, op, UVM_ALL_ON)

        `uvm_field_int(addr, UVM_ALL_ON)
        `uvm_field_int(data, UVM_ALL_ON)
        `uvm_field_int(strb, UVM_ALL_ON)

        `uvm_field_int(aw_delay, UVM_ALL_ON)
        `uvm_field_int(w_delay, UVM_ALL_ON)
        `uvm_field_int(ar_delay, UVM_ALL_ON)
        `uvm_field_int(bready_delay, UVM_ALL_ON)
        `uvm_field_int(rready_delay, UVM_ALL_ON)

        `uvm_field_int(rdata, UVM_ALL_ON)
        `uvm_field_int(resp, UVM_ALL_ON)

    `uvm_object_utils_end

    function new(string name = "axi_lite_item");

        super.new(name);

    endfunction

endclass

`endif
