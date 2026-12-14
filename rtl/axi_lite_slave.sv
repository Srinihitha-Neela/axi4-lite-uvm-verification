`timescale 1ns/1ps

module axi_lite_slave (
    input  logic        aclk,
    input  logic        aresetn,

    // Write address channel
    input  logic [31:0] s_axi_awaddr,
    input  logic [2:0]  s_axi_awprot,
    input  logic        s_axi_awvalid,
    output logic        s_axi_awready,

    // Write data channel
    input  logic [31:0] s_axi_wdata,
    input  logic [3:0]  s_axi_wstrb,
    input  logic        s_axi_wvalid,
    output logic        s_axi_wready,

    // Write response channel
    output logic [1:0]  s_axi_bresp,
    output logic        s_axi_bvalid,
    input  logic        s_axi_bready,

    // Read address channel
    input  logic [31:0] s_axi_araddr,
    input  logic [2:0]  s_axi_arprot,
    input  logic        s_axi_arvalid,
    output logic        s_axi_arready,

    // Read data channel
    output logic [31:0] s_axi_rdata,
    output logic [1:0]  s_axi_rresp,
    output logic        s_axi_rvalid,
    input  logic        s_axi_rready,

    // Peripheral inputs
    input  logic [31:0] status_i,
    input  logic [31:0] irq_set_i
);

    // AXI response codes
    localparam logic [1:0] OKAY   = 2'b00;
    localparam logic [1:0] SLVERR = 2'b10;
    localparam logic [1:0] DECERR = 2'b11;

    // Register addresses
    localparam logic [31:0] ADDR_CTRL       = 32'h0000_0000;
    localparam logic [31:0] ADDR_STATUS     = 32'h0000_0004;
    localparam logic [31:0] ADDR_INT_STATUS = 32'h0000_0008;
    localparam logic [31:0] ADDR_INT_ENABLE = 32'h0000_000C;
    localparam logic [31:0] ADDR_DATA0      = 32'h0000_0010;
    localparam logic [31:0] ADDR_DATA1      = 32'h0000_0014;
    localparam logic [31:0] ADDR_VERSION    = 32'h0000_0018;
    localparam logic [31:0] ADDR_SCRATCH    = 32'h0000_001C;

    localparam logic [31:0] VERSION_VALUE = 32'h0001_0000;

    // Register storage
    logic [31:0] ctrl_reg;
    logic [31:0] int_status_reg;
    logic [31:0] int_enable_reg;
    logic [31:0] data0_reg;
    logic [31:0] data1_reg;
    logic [31:0] scratch_reg;

    // Independent write channel storage
    logic        aw_pending;
    logic        w_pending;
    logic [31:0] awaddr_reg;
    logic [31:0] wdata_reg;
    logic [3:0]  wstrb_reg;

    logic [31:0] write_mask;
    logic        write_commit;

    // Convert byte strobes into a 32-bit mask
    function automatic logic [31:0] strobe_mask (
        input logic [3:0] strb
    );
        return {
            {8{strb[3]}},
            {8{strb[2]}},
            {8{strb[1]}},
            {8{strb[0]}}
        };
    endfunction

    // Update only enabled bytes
    function automatic logic [31:0] apply_wstrb (
        input logic [31:0] old_data,
        input logic [31:0] new_data,
        input logic [3:0]  strb
    );
        logic [31:0] mask;

        mask = strobe_mask(strb);

        return (old_data & ~mask) |
               (new_data & mask);
    endfunction

    assign write_mask = strobe_mask(wstrb_reg);

    assign write_commit =
        aw_pending &&
        w_pending  &&
        !s_axi_bvalid &&
        !s_axi_rvalid;

    // READY generation
    // Writes have priority when read and write
    // requests are presented simultaneously.

    always_comb begin
        s_axi_awready = 1'b0;
        s_axi_wready  = 1'b0;
        s_axi_arready = 1'b0;

        if (aresetn &&
            !s_axi_bvalid &&
            !s_axi_rvalid) begin

            s_axi_awready = !aw_pending;
            s_axi_wready  = !w_pending;

            s_axi_arready =
                !aw_pending &&
                !w_pending &&
                !s_axi_awvalid &&
                !s_axi_wvalid;
        end
    end

    // Register operations and AXI channel control
    always_ff @(posedge aclk or negedge aresetn) begin
        if (!aresetn) begin

            ctrl_reg       <= 32'h0000_0000;
            int_status_reg <= 32'h0000_0000;
            int_enable_reg <= 32'h0000_0000;
            data0_reg      <= 32'h0000_0000;
            data1_reg      <= 32'h0000_0000;
            scratch_reg    <= 32'h0000_0000;

            aw_pending <= 1'b0;
            w_pending  <= 1'b0;

            awaddr_reg <= 32'h0000_0000;
            wdata_reg  <= 32'h0000_0000;
            wstrb_reg  <= 4'b0000;

            s_axi_bvalid <= 1'b0;
            s_axi_bresp  <= OKAY;

            s_axi_rvalid <= 1'b0;
            s_axi_rresp  <= OKAY;
            s_axi_rdata  <= 32'h0000_0000;

        end else begin

            // Hardware interrupt setting
            int_status_reg <= int_status_reg | irq_set_i;

            // Capture write address
            if (s_axi_awvalid && s_axi_awready) begin
                awaddr_reg <= s_axi_awaddr;
                aw_pending <= 1'b1;
            end

            // Capture write data independently
            if (s_axi_wvalid && s_axi_wready) begin
                wdata_reg <= s_axi_wdata;
                wstrb_reg <= s_axi_wstrb;
                w_pending <= 1'b1;
            end

            // Perform write only after both handshakes
            if (write_commit) begin

                s_axi_bvalid <= 1'b1;
                s_axi_bresp  <= OKAY;

                aw_pending <= 1'b0;
                w_pending  <= 1'b0;

                case (awaddr_reg)

                    ADDR_CTRL: begin
                        ctrl_reg <=
                            apply_wstrb(
                                ctrl_reg,
                                wdata_reg,
                                wstrb_reg
                            ) & 32'h0000_000F;
                    end

                    ADDR_STATUS,
                    ADDR_VERSION: begin
                        s_axi_bresp <= SLVERR;
                    end

                    ADDR_INT_STATUS: begin
                        // W1C: writing 1 clears the bit.
                        // Hardware set has priority.
                        int_status_reg <=
                            (int_status_reg &
                             ~(wdata_reg & write_mask))
                            | irq_set_i;
                    end

                    ADDR_INT_ENABLE: begin
                        int_enable_reg <= apply_wstrb(
                            int_enable_reg,
                            wdata_reg,
                            wstrb_reg
                        );
                    end

                    ADDR_DATA0: begin
                        data0_reg <= apply_wstrb(
                            data0_reg,
                            wdata_reg,
                            wstrb_reg
                        );
                    end

                    ADDR_DATA1: begin
                        data1_reg <= apply_wstrb(
                            data1_reg,
                            wdata_reg,
                            wstrb_reg
                        );
                    end

                    ADDR_SCRATCH: begin
                        scratch_reg <= apply_wstrb(
                            scratch_reg,
                            wdata_reg,
                            wstrb_reg
                        );
                    end

                    default: begin
                        s_axi_bresp <= DECERR;
                    end

                endcase
            end

            // Complete write response handshake
            if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end

            // Read address handshake
            if (s_axi_arvalid && s_axi_arready) begin

                s_axi_rvalid <= 1'b1;
                s_axi_rresp  <= OKAY;

                case (s_axi_araddr)

                    ADDR_CTRL:
                        s_axi_rdata <= ctrl_reg;

                    ADDR_STATUS:
                        s_axi_rdata <= status_i;

                    ADDR_INT_STATUS:
                        s_axi_rdata <= int_status_reg;

                    ADDR_INT_ENABLE:
                        s_axi_rdata <= int_enable_reg;

                    ADDR_DATA0:
                        s_axi_rdata <= data0_reg;

                    ADDR_DATA1:
                        s_axi_rdata <= data1_reg;

                    ADDR_VERSION:
                        s_axi_rdata <= VERSION_VALUE;

                    ADDR_SCRATCH:
                        s_axi_rdata <= scratch_reg;

                    default: begin
                        s_axi_rdata <= 32'h0000_0000;
                        s_axi_rresp <= DECERR;
                    end

                endcase
            end

            // Complete read data handshake
            if (s_axi_rvalid && s_axi_rready) begin
                s_axi_rvalid <= 1'b0;
            end

        end
    end

endmodule
