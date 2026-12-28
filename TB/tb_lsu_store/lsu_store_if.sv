`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface lsu_store_if (input logic clk);
    logic            valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    f3_e             f3;
    logic [XLEN-1:0] addr;
    logic [XLEN-1:0] rs2_data;
    logic            mem_re;
    logic            mem_wri;
    // ---- output của DUT ----
    logic [3:0]      mask;
    dev_sel_e        dev_sel;
    logic [XLEN-1:0] sram_wdata;
    logic [3:0]      sram_mask;
    logic            sram_we;
    logic [7:0]      uart_tx_data;
    logic            uart_tx_valid;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, f3, addr, rs2_data, mem_re, mem_wri;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, f3, addr, rs2_data, mem_re, mem_wri;
        input mask, dev_sel, sram_wdata, sram_mask, sram_we, uart_tx_data, uart_tx_valid;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
