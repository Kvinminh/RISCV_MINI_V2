`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface br_jump_if (input logic clk);
    logic            valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    logic [XLEN-1:0] rs1_data;
    logic [XLEN-1:0] rs2_data;
    logic [XLEN-1:0] alu_ex;
    logic [XLEN-1:0] alu_mem;
    logic [XLEN-1:0] alu_wb;
    for_sel_e        for_id_a;
    for_sel_e        for_id_b;
    f3_e             f3;
    logic            br_en;
    logic            jalr;
    logic [XLEN-1:0] pc_cur;
    logic [XLEN-1:0] imm;
    // ---- output của DUT ----
    logic [XLEN-1:0] compare_a;
    logic [XLEN-1:0] compare_b;
    logic            br_taken;
    logic [XLEN-1:0] addr_a;
    logic [XLEN-1:0] addr_b;
    logic [XLEN-1:0] pc_jump;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, rs1_data, rs2_data, alu_ex, alu_mem, alu_wb, for_id_a, for_id_b, f3, br_en, jalr, pc_cur, imm;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, rs1_data, rs2_data, alu_ex, alu_mem, alu_wb, for_id_a, for_id_b, f3, br_en, jalr, pc_cur, imm;
        input compare_a, compare_b, br_taken, addr_a, addr_b, pc_jump;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
