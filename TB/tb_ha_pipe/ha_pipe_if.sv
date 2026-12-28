`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface ha_pipe_if (input logic clk);
    logic            valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    logic            rst_n;
    riscv_reg_e      rs1_addr;
    riscv_reg_e      rs2_addr;
    logic            rs1_used;
    logic            rs2_used;
    logic            jump_en;
    logic            br_en;
    logic            br_taken;
    for_info_t       for_info_ex;
    for_info_t       for_info_mem;
    logic [XLEN-1:0] pc_next;
    if_id_reg_t      if_reg;
    id_ex_reg_t      id_reg;
    ex_mem_reg_t     ex_reg;
    mem_wb_reg_t     mem_reg;
    // ---- output của DUT ----
    hzd_ctrl_t       hzd_ctrl;
    logic [XLEN-1:0] pc_cur;
    if_id_reg_t      reg_id;
    id_ex_reg_t      reg_ex;
    ex_mem_reg_t     reg_mem;
    mem_wb_reg_t     reg_wb;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, rst_n, rs1_addr, rs2_addr, rs1_used, rs2_used, jump_en, br_en, br_taken, for_info_ex, for_info_mem, pc_next, if_reg, id_reg, ex_reg, mem_reg;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, rst_n, rs1_addr, rs2_addr, rs1_used, rs2_used, jump_en, br_en, br_taken, for_info_ex, for_info_mem, pc_next, if_reg, id_reg, ex_reg, mem_reg;
        input hzd_ctrl, pc_cur, reg_id, reg_ex, reg_mem, reg_wb;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
