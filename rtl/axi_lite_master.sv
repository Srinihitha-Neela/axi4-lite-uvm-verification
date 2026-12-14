`timescale 1ns/1ps

module axi_lite_master (

    input  logic        aclk,
    input  logic        aresetn,

    // Command interface
    input  logic        cmd_valid,
    output logic        cmd_ready,
    input  logic        cmd_write,
    input  logic [31:0] cmd_addr,
    input  logic [31:0] cmd_wdata,
    input  logic [3:0]  cmd_wstrb,

    // Response interface
    output logic        rsp_valid,
    output logic [31:0] rsp_rdata,
    output logic [1:0]  rsp_resp,

    // AXI write address channel
    output logic [31:0] m_axi_awaddr,
    output logic [2:0]  m_axi_awprot,
    output logic        m_axi_awvalid,
    input  logic        m_axi_awready,

    // AXI write data channel
    output logic [31:0] m_axi_wdata,
    output logic [3:0]  m_axi_wstrb,
    output logic        m_axi_wvalid,
    input  logic        m_axi_wready,

    // AXI write response channel
    input  logic [1:0]  m_axi_bresp,
    input  logic        m_axi_bvalid,
    output logic        m_axi_bready,

    // AXI read address channel
    output logic [31:0] m_axi_araddr,
    output logic [2:0]  m_axi_arprot,
    output logic        m_axi_arvalid,
    input  logic        m_axi_arready,

    // AXI read data channel
    input  logic [31:0] m_axi_rdata,
    input  logic [1:0]  m_axi_rresp,
    input  logic        m_axi_rvalid,
    output logic        m_axi_rready
);

    // FSM state definitions
    typedef enum logic [2:0] {
        IDLE,
        WRITE_SEND,
        WRITE_RESP,
        READ_ADDR,
        READ_DATA,
        COMPLETE
    } state_t;

    state_t state;

    // Internal command storage
    logic [31:0] addr_reg;
    logic [31:0] wdata_reg;
    logic [3:0]  wstrb_reg;

    // Independent write handshake flags
    logic aw_done;
    logic w_done;

    // Handshake detection
    logic aw_handshake;
    logic w_handshake;
    logic b_handshake;
    logic ar_handshake;
    logic r_handshake;

    assign aw_handshake =
        m_axi_awvalid && m_axi_awready;

    assign w_handshake =
        m_axi_wvalid && m_axi_wready;

    assign b_handshake =
        m_axi_bvalid && m_axi_bready;

    assign ar_handshake =
        m_axi_arvalid && m_axi_arready;

    assign r_handshake =
        m_axi_rvalid && m_axi_rready;

    // Command and response control
    assign cmd_ready = aresetn && (state == IDLE);

    assign rsp_valid = aresetn && (state == COMPLETE);

    // AXI address and data outputs
    assign m_axi_awaddr = addr_reg;
    assign m_axi_awprot = 3'b000;

    assign m_axi_wdata = wdata_reg;
    assign m_axi_wstrb = wstrb_reg;

    assign m_axi_araddr = addr_reg;
    assign m_axi_arprot = 3'b000;

    // AXI channel control signals
    always_comb begin

        m_axi_awvalid = 1'b0;
        m_axi_wvalid  = 1'b0;
        m_axi_bready  = 1'b0;

        m_axi_arvalid = 1'b0;
        m_axi_rready  = 1'b0;

        if (aresetn) begin

            case (state)

                WRITE_SEND: begin

                    // Keep each VALID asserted until
                    // its own handshake completes.
                    m_axi_awvalid = !aw_done;
                    m_axi_wvalid  = !w_done;

                end

                WRITE_RESP: begin

                    m_axi_bready = 1'b1;

                end

                READ_ADDR: begin

                    m_axi_arvalid = 1'b1;

                end

                READ_DATA: begin

                    m_axi_rready = 1'b1;

                end

                default: begin

                    m_axi_awvalid = 1'b0;
                    m_axi_wvalid  = 1'b0;
                    m_axi_bready  = 1'b0;
                    m_axi_arvalid = 1'b0;
                    m_axi_rready  = 1'b0;

                end

            endcase

        end

    end

    // Sequential FSM and data storage
    always_ff @(posedge aclk or negedge aresetn) begin

        if (!aresetn) begin

            state <= IDLE;

            addr_reg  <= 32'h0000_0000;
            wdata_reg <= 32'h0000_0000;
            wstrb_reg <= 4'b0000;

            aw_done <= 1'b0;
            w_done  <= 1'b0;

            rsp_rdata <= 32'h0000_0000;
            rsp_resp  <= 2'b00;

        end else begin

            case (state)

                // Accept a new command
                IDLE: begin

                    aw_done <= 1'b0;
                    w_done  <= 1'b0;

                    if (cmd_valid && cmd_ready) begin

                        addr_reg  <= cmd_addr;
                        wdata_reg <= cmd_wdata;
                        wstrb_reg <= cmd_wstrb;

                        if (cmd_write) begin
                            state <= WRITE_SEND;
                        end else begin
                            state <= READ_ADDR;
                        end

                    end

                end

                // Send address and data independently
                WRITE_SEND: begin

                    if (aw_handshake) begin
                        aw_done <= 1'b1;
                    end

                    if (w_handshake) begin
                        w_done <= 1'b1;
                    end

                    // Handle simultaneous or separate
                    // AW and W handshakes.
                    if ((aw_done || aw_handshake) &&
                        (w_done  || w_handshake)) begin

                        state <= WRITE_RESP;

                    end

                end

                // Receive write response
                WRITE_RESP: begin

                    if (b_handshake) begin

                        rsp_resp  <= m_axi_bresp;
                        rsp_rdata <= 32'h0000_0000;

                        state <= COMPLETE;

                    end

                end

                // Send read address
                READ_ADDR: begin

                    if (ar_handshake) begin

                        state <= READ_DATA;

                    end

                end

                // Receive read data and response
                READ_DATA: begin

                    if (r_handshake) begin

                        rsp_rdata <= m_axi_rdata;
                        rsp_resp  <= m_axi_rresp;

                        state <= COMPLETE;

                    end

                end

                // Response valid for one clock cycle
                COMPLETE: begin

                    state <= IDLE;

                end

                default: begin

                    state <= IDLE;

                end

            endcase

        end

    end

endmodule
