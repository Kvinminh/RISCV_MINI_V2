`timescale 1ns/1ps
// Gắn trong ex_stage_top, lấy clk và valid từ interface
module ex_stage_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic            clk,
    input logic            valid,
    input id_ex_reg_t      reg_ex,
    input for_info_t       for_info_mem,
    input for_info_t       for_info_wb,
    input logic [XLEN-1:0] alu_mem,
    input logic [XLEN-1:0] alu_wb,
    input alu_ctrl_e       alu_ctrl,
    input logic [XLEN-1:0] A,
    input logic [XLEN-1:0] B,
    input ex_mem_reg_t     ex_reg
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({reg_ex, for_info_mem, for_info_wb, alu_mem, alu_wb}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({alu_ctrl, A, B, ex_reg}))
        else $error("[AP-2] output co X/Z");

    // AP-3: tín hiệu điều khiển đi thẳng qua EX
    AP_3_PASS : assert property (ex_reg.rd_addr == reg_ex.rd_addr && ex_reg.pc_4 == reg_ex.pc_4 &&
                                 ex_reg.mem_ctrl == reg_ex.mem_ctrl && ex_reg.wb_ctrl == reg_ex.wb_ctrl)
        else $error("[AP-3] tin hieu dieu khien bi doi qua EX");

    // AP-4: tính địa chỉ thì ALU phải cộng
    AP_4_ADDR : assert property (reg_ex.ex_ctrl.alu_op == ALU_ADD_SUB |-> ex_reg.alu == A + B)
        else $error("[AP-4] A=%h B=%h alu=%h", A, B, ex_reg.alu);

    // AP-5: I-type không bao giờ ra SUB
    AP_5_NO_SUBI : assert property (reg_ex.ex_ctrl.alu_op == ALU_ITYPE |-> alu_ctrl != ALU_SUB)
        else $error("[AP-5] I-type nhung alu_ctrl = SUB");

    COV_BOTH : cover property (for_info_mem.reg_en && for_info_wb.reg_en && for_info_mem.rd_addr == for_info_wb.rd_addr);
endmodule
