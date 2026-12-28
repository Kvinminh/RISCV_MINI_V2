`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface if_stage_if (input logic clk);
    logic            valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    logic            rst_n;
    logic            stall_pc;
    jump_t           jump;
    logic [XLEN-1:0] ins;
    // ---- output của DUT ----
    if_id_reg_t      if_reg;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, rst_n, stall_pc, jump, ins;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, rst_n, stall_pc, jump, ins;
        input if_reg;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
