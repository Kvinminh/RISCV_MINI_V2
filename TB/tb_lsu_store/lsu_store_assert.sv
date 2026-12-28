`timescale 1ns/1ps
// Gắn trong lsu_store_top, lấy clk và valid từ interface
module lsu_store_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic            clk,
    input logic            valid,
    input f3_e             f3,
    input logic [XLEN-1:0] addr,
    input logic [XLEN-1:0] rs2_data,
    input logic            mem_re,
    input logic            mem_wri,
    input logic [3:0]      mask,
    input dev_sel_e        dev_sel,
    input logic [XLEN-1:0] sram_wdata,
    input logic [3:0]      sram_mask,
    input logic            sram_we,
    input logic [7:0]      uart_tx_data,
    input logic            uart_tx_valid
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({f3, addr, rs2_data, mem_re, mem_wri}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({mask, dev_sel, sram_wdata, sram_mask, sram_we, uart_tx_data, uart_tx_valid}))
        else $error("[AP-2] output co X/Z");

    // AP-3: không bao giờ ghi SRAM và UART cùng lúc
    AP_3_ONE_DEV : assert property (!(sram_we && uart_tx_valid))
        else $error("[AP-3] ghi SRAM va UART cung luc");

    // AP-4: không phải store thì không ghi gì cả
    AP_4_NO_WRITE : assert property (!mem_wri |-> !sram_we && !uart_tx_valid)
        else $error("[AP-4] mem_wri=0 nhung van ghi");

    // AP-5: ghi SRAM thì phải có ít nhất 1 byte được chọn
    AP_5_MASK : assert property (sram_we |-> sram_mask != 4'b0000)
        else $error("[AP-5] sram_we=1 nhung mask=0");

    COV_SB3 : cover property (sram_we && sram_mask == 4'b1000);
endmodule
