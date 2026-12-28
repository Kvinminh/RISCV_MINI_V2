// Đường STORE của MEM: lsu_ctrl + address_decoder + store_unit
module lsu_store
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input  f3_e             f3,
    input  logic [XLEN-1:0] addr,
    input  logic [XLEN-1:0] rs2_data,
    input  logic            mem_re,
    input  logic            mem_wri,
    output logic [3:0]      mask,
    output dev_sel_e        dev_sel,
    output logic [XLEN-1:0] sram_wdata,
    output logic [3:0]      sram_mask,
    output logic            sram_we,
    output logic [7:0]      uart_tx_data,
    output logic            uart_tx_valid
);
    lsu_ctrl u_lsu_ctrl (
        .f3_mem_i     (f3),
        .alu_result_i (addr[1:0]),
        .mask_o       (mask)
    );

    address_decoder u_address_decoder (
        .alu_result_i (addr),
        .mem_re       (mem_re),
        .mem_wri      (mem_wri),
        .dev_sel_o    (dev_sel)
    );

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
endmodule
