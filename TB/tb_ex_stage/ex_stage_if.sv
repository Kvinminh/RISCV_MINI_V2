`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface ex_stage_if (input logic clk);
    logic            valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    id_ex_reg_t      reg_ex;
    for_info_t       for_info_mem;
    for_info_t       for_info_wb;
    logic [XLEN-1:0] alu_mem;
    logic [XLEN-1:0] alu_wb;
    // ---- output của DUT ----
    alu_ctrl_e       alu_ctrl;
    logic [XLEN-1:0] A;
    logic [XLEN-1:0] B;
    ex_mem_reg_t     ex_reg;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, reg_ex, for_info_mem, for_info_wb, alu_mem, alu_wb;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, reg_ex, for_info_mem, for_info_wb, alu_mem, alu_wb;
        input alu_ctrl, A, B, ex_reg;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
