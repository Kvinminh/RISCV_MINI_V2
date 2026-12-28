`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface wb_stage_if (input logic clk);
    logic        valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    mem_wb_reg_t reg_wb;
    // ---- output của DUT ----
    regfile_wb   wb;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, reg_wb;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, reg_wb;
        input wb;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
