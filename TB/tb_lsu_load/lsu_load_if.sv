`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface lsu_load_if (input logic clk);
    logic            valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    f3_e             f3;
    logic [XLEN-1:0] addr;
    logic            mem_re;
    logic            mem_wri;
    logic            extension;
    logic [XLEN-1:0] sram_rdata;
    logic [XLEN-1:0] uart_rdata;
    // ---- output của DUT ----
    logic [3:0]      mask;
    dev_sel_e        dev_sel;
    logic [XLEN-1:0] rdata_raw;
    logic [XLEN-1:0] mem_rdata;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, f3, addr, mem_re, mem_wri, extension, sram_rdata, uart_rdata;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, f3, addr, mem_re, mem_wri, extension, sram_rdata, uart_rdata;
        input mask, dev_sel, rdata_raw, mem_rdata;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
