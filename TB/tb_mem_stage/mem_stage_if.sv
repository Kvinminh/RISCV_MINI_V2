`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface mem_stage_if (input logic clk);
    logic            valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    ex_mem_reg_t     reg_mem;
    logic [XLEN-1:0] sram_rdata;
    logic [XLEN-1:0] uart_rdata;
    // ---- output của DUT ----
    dev_sel_e        dev_sel;
    mem_wb_reg_t     mem_reg;
    for_info_t       for_mem_reg;
    logic [XLEN-1:0] sram_wdata;
    logic [3:0]      sram_mask;
    logic            sram_we;
    logic [7:0]      uart_tx_data;
    logic            uart_tx_valid;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, reg_mem, sram_rdata, uart_rdata;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, reg_mem, sram_rdata, uart_rdata;
        input dev_sel, mem_reg, for_mem_reg, sram_wdata, sram_mask, sram_we, uart_tx_data, uart_tx_valid;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
