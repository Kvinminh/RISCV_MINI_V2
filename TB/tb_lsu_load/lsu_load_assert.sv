`timescale 1ns/1ps
// Gắn trong lsu_load_top, lấy clk và valid từ interface
module lsu_load_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic            clk,
    input logic            valid,
    input f3_e             f3,
    input logic [XLEN-1:0] addr,
    input logic            mem_re,
    input logic            mem_wri,
    input logic            extension,
    input logic [XLEN-1:0] sram_rdata,
    input logic [XLEN-1:0] uart_rdata,
    input logic [3:0]      mask,
    input dev_sel_e        dev_sel,
    input logic [XLEN-1:0] rdata_raw,
    input logic [XLEN-1:0] mem_rdata
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({f3, addr, mem_re, mem_wri, extension, sram_rdata, uart_rdata}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({mask, dev_sel, rdata_raw, mem_rdata}))
        else $error("[AP-2] output co X/Z");

    // AP-3: không truy cập thiết bị có dữ liệu thì đọc ra 0
    AP_3_NO_DEV : assert property (!(dev_sel inside {DEV_SRAM, DEV_UART}) |-> rdata_raw == '0 && mem_rdata == '0)
        else $error("[AP-3] khong co thiet bi nhung rdata=%h", mem_rdata);

    // AP-4: LBU / LHU không bao giờ có bit cao
    AP_4_ZEXT_B : assert property (mem_re && f3 == F3_100 |-> mem_rdata[31:8] == '0)
        else $error("[AP-4] LBU sai: %h", mem_rdata);
    AP_4_ZEXT_H : assert property (mem_re && f3 == F3_101 |-> mem_rdata[31:16] == '0)
        else $error("[AP-4] LHU sai: %h", mem_rdata);

    COV_SEXT : cover property (mem_re && f3 == F3_000 && mem_rdata[31]);
endmodule
