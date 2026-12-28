`timescale 1ns/1ps
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

interface sram_uart_if (input logic clk);
    logic            valid;      // 1 = driver đang đưa một txn thật vào DUT
    // ---- input của DUT ----
    logic [XLEN-1:0] addr;
    logic [XLEN-1:0] rs2_data;
    logic            mem_wri;
    logic [3:0]      mask;
    dev_sel_e        dev_sel;
    // ---- output của DUT ----
    logic [XLEN-1:0] rdata_raw;
    logic            uart_tx_valid;
    logic [7:0]      uart_tx_data;

    // Driver: đẩy tín hiệu ra SAU posedge 1ns
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output valid, addr, rs2_data, mem_wri, mask, dev_sel;
    endclocking

    // Monitor: lấy mẫu NGAY TRƯỚC posedge kế tiếp, lúc DUT đã ổn định
    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input valid, addr, rs2_data, mem_wri, mask, dev_sel;
        input rdata_raw, uart_tx_valid, uart_tx_data;
    endclocking

    modport DRV (clocking drv_cb, input clk);
    modport MON (clocking mon_cb, input clk);
endinterface
