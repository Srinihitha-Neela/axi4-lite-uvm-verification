`ifndef AXI_LITE_SLAVE_DRIVER_SV
`define AXI_LITE_SLAVE_DRIVER_SV

class axi_lite_slave_driver extends uvm_component;

    `uvm_component_utils(axi_lite_slave_driver)

    axi_lite_agent_config cfg;

    virtual axi_lite_if vif;

    bit [31:0] mem [8];

    function new(
        string name = "axi_lite_slave_driver",
        uvm_component parent = null
    );

        super.new(name, parent);

    endfunction

    function void build_phase(uvm_phase phase);

        super.build_phase(phase);

        if (!uvm_config_db#(
            axi_lite_agent_config
        )::get(this, "", "cfg", cfg)) begin

            `uvm_fatal(
                "SLV_CFG",
                "Slave configuration not found"
            )

        end

        vif = cfg.vif;

        if (vif == null)
            `uvm_fatal("SLV_VIF", "Null interface")

    endfunction

    function void reset_memory();

        foreach (mem[i])
            mem[i] = 32'h0;

        mem[6] = 32'h0001_0000;

    endfunction

    function logic [1:0] execute_write(
        bit [31:0] addr,
        bit [31:0] data,
        bit [3:0] strb
    );

        bit [31:0] mask;
        int unsigned index;

        if ((addr > 32'h1C) ||
            (addr[1:0] != 0))
            return 2'b11;

        index = addr >> 2;

        if ((index == 1) || (index == 6))
            return 2'b10;

        mask = {
            {8{strb[3]}},
            {8{strb[2]}},
            {8{strb[1]}},
            {8{strb[0]}}
        };

        if (index == 2) begin

            mem[index] =
                mem[index] & ~(data & mask);

        end else begin

            mem[index] =
                (mem[index] & ~mask) |
                (data & mask);

        end

        if (index == 0)
            mem[index] &= 32'hF;

        return 2'b00;

    endfunction

    task execute_read(
        input bit [31:0] addr,
        output logic [31:0] data,
        output logic [1:0] resp
    );

        data = 32'h0;
        resp = 2'b00;

        if ((addr > 32'h1C) ||
            (addr[1:0] != 0)) begin

            resp = 2'b11;

        end else begin

            data = mem[addr >> 2];

        end

    endtask

    task receive_aw(
        output bit [31:0] addr
    );

        int unsigned delay_cycles;

        delay_cycles = $urandom_range(5, 0);

        repeat (delay_cycles)
            @(vif.drv_cb);

        @(vif.slv_cb);

        vif.slv_cb.awready <= 1'b1;

        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.awvalid !== 1'b1
        );

        addr = vif.mon_cb.awaddr;

        @(vif.slv_cb);

        vif.slv_cb.awready <= 1'b0;

    endtask

    task receive_w(
        output bit [31:0] data,
        output bit [3:0] strb
    );

        int unsigned delay_cycles;

        delay_cycles = $urandom_range(5, 0);

        repeat (delay_cycles)
            @(vif.slv_cb);

        @(vif.slv_cb);

        vif.slv_cb.wready <= 1'b1;

        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.wvalid !== 1'b1
        );

        data = vif.mon_cb.wdata;
        strb = vif.mon_cb.wstrb;

        @(vif.slv_cb);

        vif.slv_cb.wready <= 1'b0;

    endtask

    task respond_write();

        bit [31:0] addr;
        bit [31:0] data;
        bit [3:0] strb;
        logic [1:0] resp;

        fork

            receive_aw(addr);

            receive_w(data, strb);

        join

        resp = execute_write(addr, data, strb);

        repeat ($urandom_range(5, 0))
            @(vif.slv_cb);

        @(vif.slv_cb);

        vif.slv_cb.bresp  <= resp;
        vif.slv_cb.bvalid <= 1'b1;

        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.bready !== 1'b1
        );

        @(vif.slv_cb);

        vif.slv_cb.bvalid <= 1'b0;

        `uvm_info(
            "SLV_WRITE",
            $sformatf(
                "ADDR=%08h DATA=%08h STRB=%04b RESP=%02b",
                addr, data, strb, resp
            ),
            UVM_MEDIUM
        )

    endtask

    task respond_read();

        bit [31:0] addr;
        logic [31:0] data;
        logic [1:0] resp;

        repeat ($urandom_range(5, 0))
            @(vif.slv_cb);

        @(vif.slv_cb);

        vif.slv_cb.arready <= 1'b1;

        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.arvalid !== 1'b1
        );

        addr = vif.mon_cb.araddr;

        @(vif.slv_cb);

        vif.slv_cb.arready <= 1'b0;

        execute_read(addr, data, resp);

        repeat ($urandom_range(5, 0))
            @(vif.slv_cb);

        @(vif.slv_cb);

        vif.slv_cb.rdata  <= data;
        vif.slv_cb.rresp  <= resp;
        vif.slv_cb.rvalid <= 1'b1;

        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.rready !== 1'b1
        );

        @(vif.slv_cb);

        vif.slv_cb.rvalid <= 1'b0;

        `uvm_info(
            "SLV_READ",
            $sformatf(
                "ADDR=%08h DATA=%08h RESP=%02b",
                addr, data, resp
            ),
            UVM_MEDIUM
        )

    endtask

    task run_phase(uvm_phase phase);

        reset_memory();

        @(vif.slv_cb);

        vif.slv_cb.awready <= 1'b0;
        vif.slv_cb.wready  <= 1'b0;
        vif.slv_cb.bvalid  <= 1'b0;
        vif.slv_cb.bresp   <= 2'b00;

        vif.slv_cb.arready <= 1'b0;
        vif.slv_cb.rvalid  <= 1'b0;
        vif.slv_cb.rdata   <= 32'h0;
        vif.slv_cb.rresp   <= 2'b00;

        do begin

            @(vif.mon_cb);

        end while (
            vif.mon_cb.aresetn !== 1'b1
        );

        forever begin

            @(vif.mon_cb);

            if (vif.mon_cb.awvalid ||
                vif.mon_cb.wvalid) begin

                respond_write();

            end else if (vif.mon_cb.arvalid) begin

                respond_read();

            end

        end

    endtask

endclass

`endif
