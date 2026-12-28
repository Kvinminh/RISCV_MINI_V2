`timescale 1ns/1ps
// Gắn trong wb_stage_top, lấy clk và valid từ interface
module wb_stage_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic        clk,
    input logic        valid,
    input mem_wb_reg_t reg_wb,
    input regfile_wb   wb
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({reg_wb}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({wb}))
        else $error("[AP-2] output co X/Z");

    // AP-3: rd và reg_en đi thẳng qua WB
    AP_3_PASS : assert property (wb.rd_addr == reg_wb.rd_addr && wb.reg_en == reg_wb.wb_ctrl.reg_en)
        else $error("[AP-3] rd/reg_en bi doi");

    // AP-4: dữ liệu ghi phải là một trong ba nguồn
    AP_4_SRC : assert property (reg_wb.wb_ctrl.sel_wb != 2'b11 |->
                                (wb.rd_data == reg_wb.pc_4 || wb.rd_data == reg_wb.alu_result ||
                                 wb.rd_data == reg_wb.mem_rdata))
        else $error("[AP-4] rd_data=%h khong thuoc nguon nao", wb.rd_data);

    COV_LOAD : cover property (reg_wb.wb_ctrl.sel_wb == MEM_RDATA && wb.reg_en);
endmodule
