`timescale 1ns/1ps
// Gắn trong mem_stage_top, lấy clk và valid từ interface
module mem_stage_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic            clk,
    input logic            valid,
    input ex_mem_reg_t     reg_mem,
    input logic [XLEN-1:0] sram_rdata,
    input logic [XLEN-1:0] uart_rdata,
    input dev_sel_e        dev_sel,
    input mem_wb_reg_t     mem_reg,
    input for_info_t       for_mem_reg,
    input logic [XLEN-1:0] sram_wdata,
    input logic [3:0]      sram_mask,
    input logic            sram_we,
    input logic [7:0]      uart_tx_data,
    input logic            uart_tx_valid
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({reg_mem, sram_rdata, uart_rdata}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({dev_sel, mem_reg, for_mem_reg, sram_wdata, sram_mask, sram_we, uart_tx_data, uart_tx_valid}))
        else $error("[AP-2] output co X/Z");

    // AP-3: chỉ store mới được ghi, và chỉ ghi một thiết bị
    AP_3_WRITE : assert property ((sram_we || uart_tx_valid) |-> reg_mem.mem_ctrl.dmem_wri && !(sram_we && uart_tx_valid))
        else $error("[AP-3] ghi sai: we=%b uart=%b", sram_we, uart_tx_valid);

    // AP-4: thông tin forward khớp với lệnh đang ở MEM
    AP_4_FWD : assert property (for_mem_reg.rd_addr == mem_reg.rd_addr && for_mem_reg.reg_en == mem_reg.wb_ctrl.reg_en)
        else $error("[AP-4] forward info khong khop");

    // AP-5: không truy cập bộ nhớ thì không chọn thiết bị nào
    AP_5_IDLE : assert property (!reg_mem.mem_ctrl.dmem_re && !reg_mem.mem_ctrl.dmem_wri |-> dev_sel == DEV_NONE)
        else $error("[AP-5] dev_sel=%h khi khong truy cap", dev_sel);

    COV_UART_ST : cover property (uart_tx_valid);
endmodule
