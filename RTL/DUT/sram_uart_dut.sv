// Bộ nhớ và ngoại vi: store_unit -> sram / uart -> read_data_mux
module sram_uart
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input  logic            clk,
    input  logic [XLEN-1:0] addr,
    input  logic [XLEN-1:0] rs2_data,
    input  logic            mem_wri,
    input  logic [3:0]      mask,
    input  dev_sel_e        dev_sel,
    output logic [XLEN-1:0] rdata_raw,
    output logic            uart_tx_valid,
    output logic [7:0]      uart_tx_data
);
    logic [31:0] sram_wdata, sram_rdata, uart_rdata;
    logic [3:0]  sram_mask;
    logic        sram_we;

    store_unit u_store_unit (
        .rs2_data_i      (rs2_data),
        .alu_result_i    (addr),
        .mem_wri_i       (mem_wri),
        .mask_i          (mask),
        .dev_sel_i       (dev_sel),
        .sram_wdata_o    (sram_wdata),
        .sram_mask_o     (sram_mask),
        .sram_we_o       (sram_we),
        .uart_tx_data_o  (uart_tx_data),
        .uart_tx_valid_o (uart_tx_valid)
    );

    sram u_sram (
        .clk          (clk),
        .addr         (addr),
        .sram_wdata_i (sram_wdata),
        .sram_mask_i  (sram_mask),
        .sram_we_i    (sram_we),
        .dev_sel_i    (dev_sel),
        .rdata_o      (sram_rdata)
    );

    uart u_uart (
        .clk          (clk),
        .tx_data_i    (uart_tx_data),
        .tx_valid_i   (uart_tx_valid),
        .uart_rdata_o (uart_rdata)
    );

    read_data_mux u_read_data_mux (
        .sram_rdata_i    (sram_rdata),
        .uart_rdata_i    (uart_rdata),
        .dev_sel_i       (dev_sel),
        .mem_rdata_raw_o (rdata_raw)
    );
endmodule
