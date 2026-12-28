`timescale 1ns/1ps
// Gắn trong sram_uart_top, lấy clk và valid từ interface
module sram_uart_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic            clk,
    input logic            valid,
    input logic [XLEN-1:0] addr,
    input logic [XLEN-1:0] rs2_data,
    input logic            mem_wri,
    input logic [3:0]      mask,
    input dev_sel_e        dev_sel,
    input logic [XLEN-1:0] rdata_raw,
    input logic            uart_tx_valid,
    input logic [7:0]      uart_tx_data
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({addr, rs2_data, mem_wri, mask, dev_sel}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({rdata_raw, uart_tx_valid, uart_tx_data}))
        else $error("[AP-2] output co X/Z");

    // AP-3: không chọn SRAM thì đọc ra 0
    AP_3_NO_SRAM : assert property (dev_sel != DEV_SRAM |-> rdata_raw == '0)
        else $error("[AP-3] dev=%h nhung rdata=%h", dev_sel, rdata_raw);

    // AP-4: UART chỉ gửi khi store vào UART
    AP_4_UART : assert property (uart_tx_valid == (mem_wri && dev_sel == DEV_UART))
        else $error("[AP-4] uart_tx_valid sai");

    // AP-5: ghi word rồi đọc lại đúng địa chỉ đó ở chu kỳ sau
    AP_5_WR_RD : assert property ((valid && mem_wri && dev_sel == DEV_SRAM && mask == 4'b1111)
                                  ##1 (dev_sel == DEV_SRAM && addr[31:2] == $past(addr[31:2]))
                                  |-> rdata_raw == $past(rs2_data))
        else $error("[AP-5] doc lai sai: %h", rdata_raw);

    COV_UART : cover property (uart_tx_valid);
endmodule
