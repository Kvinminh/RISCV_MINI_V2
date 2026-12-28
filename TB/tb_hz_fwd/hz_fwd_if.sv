`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface hz_fwd_if (input logic clk);
    logic       valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    riscv_reg_e rs1_addr;
    riscv_reg_e rs2_addr;
    logic       rs1_used;
    logic       rs2_used;
    logic       jump_en;
    logic       br_en;
    logic       br_taken;
    for_info_t  for_info_ex;
    for_info_t  for_info_mem;
    for_info_t  for_info_wb;
    // ---- output của DUT ----
    hzd_ctrl_t  hzd_ctrl;
    for_sel_e   for_id_a;
    for_sel_e   for_id_b;
    forward_e   for_ex_a;
    forward_e   for_ex_b;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, rs1_addr, rs2_addr, rs1_used, rs2_used, jump_en, br_en, br_taken, for_info_ex, for_info_mem, for_info_wb;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, rs1_addr, rs2_addr, rs1_used, rs2_used, jump_en, br_en, br_taken, for_info_ex, for_info_mem, for_info_wb;
        input hzd_ctrl, for_id_a, for_id_b, for_ex_a, for_ex_b;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
