`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface id_stage_if (input logic clk);
    logic            valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    logic            rst_n;
    if_id_reg_t      reg_id;
    regfile_wb       wb;
    for_info_t       for_info_ex;
    for_info_t       for_info_mem;
    for_info_t       for_info_wb;
    logic [XLEN-1:0] alu_ex;
    logic [XLEN-1:0] alu_mem;
    logic [XLEN-1:0] alu_wb;
    // ---- output của DUT ----
    jump_t           jump;
    hzd_ctrl_t       hzd_ctrl;
    id_ex_reg_t      id_reg;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, rst_n, reg_id, wb, for_info_ex, for_info_mem, for_info_wb, alu_ex, alu_mem, alu_wb;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, rst_n, reg_id, wb, for_info_ex, for_info_mem, for_info_wb, alu_ex, alu_mem, alu_wb;
        input jump, hzd_ctrl, id_reg;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
