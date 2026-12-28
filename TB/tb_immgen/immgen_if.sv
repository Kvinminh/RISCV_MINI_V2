`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface immgen_if (input logic clk);
    logic            valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    logic [XLEN-1:0] ins;
    immgen_sel_e     imm_sel;
    // ---- output của DUT ----
    logic [XLEN-1:0] imm_out;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, ins, imm_sel;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, ins, imm_sel;
        input imm_out;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
