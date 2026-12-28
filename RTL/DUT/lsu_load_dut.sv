// Đường LOAD của MEM: lsu_ctrl + address_decoder + read_data_mux + load_unit
module lsu_load
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input  f3_e             f3,
    input  logic [XLEN-1:0] addr,
    input  logic            mem_re,
    input  logic            mem_wri,
    input  logic            extension,
    input  logic [XLEN-1:0] sram_rdata,
    input  logic [XLEN-1:0] uart_rdata,
    output logic [3:0]      mask,
    output dev_sel_e        dev_sel,
    output logic [XLEN-1:0] rdata_raw,
    output logic [XLEN-1:0] mem_rdata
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

    read_data_mux u_read_data_mux (
        .sram_rdata_i    (sram_rdata),
        .uart_rdata_i    (uart_rdata),
        .dev_sel_i       (dev_sel),
        .mem_rdata_raw_o (rdata_raw)
    );

    load_unit u_load_unit (
        .mem_rdata_raw_i (rdata_raw),
        .mask_i          (mask),
        .extension_i     (extension),
        .mem_rdata_o     (mem_rdata)
    );
endmodule
