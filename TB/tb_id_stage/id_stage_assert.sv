`timescale 1ns/1ps
// Gắn trong id_stage_top, lấy clk và valid từ interface
module id_stage_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic            clk,
    input logic            valid,
    input logic            rst_n,
    input if_id_reg_t      reg_id,
    input regfile_wb       wb,
    input for_info_t       for_info_ex,
    input for_info_t       for_info_mem,
    input for_info_t       for_info_wb,
    input logic [XLEN-1:0] alu_ex,
    input logic [XLEN-1:0] alu_mem,
    input logic [XLEN-1:0] alu_wb,
    input jump_t           jump,
    input hzd_ctrl_t       hzd_ctrl,
    input id_ex_reg_t      id_reg
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({rst_n, reg_id, wb, for_info_ex, for_info_mem, for_info_wb, alu_ex, alu_mem, alu_wb}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({jump, hzd_ctrl, id_reg}))
        else $error("[AP-2] output co X/Z");

    // AP-3: chỉ có tối đa một trong jal / jalr / branch
    AP_3_ONE_KIND : assert property ($onehot0({jump.jal, jump.jalr, jump.br_en}))
        else $error("[AP-3] nhieu loai nhay cung luc: %b", jump);

    // AP-4: không bao giờ vừa stall vừa flush IF/ID
    AP_4_EXCL : assert property (!(hzd_ctrl.stall_if_id && hzd_ctrl.flush_if_id))
        else $error("[AP-4] stall va flush cung = 1");

    // AP-5: đọc x0 luôn ra 0
    AP_5_X0 : assert property ((id_reg.rs1_addr == REG_ZERO |-> id_reg.rs1_data == '0))
        else $error("[AP-5] x0 = %h", id_reg.rs1_data);

    // AP-6: đích của JALR luôn chẵn
    AP_6_JALR : assert property (jump.jalr |-> !jump.pc_jump[0])
        else $error("[AP-6] JALR dich le %h", jump.pc_jump);

    COV_WB_READ : cover property (wb.reg_en && wb.rd_addr != 0 && wb.rd_addr == id_reg.rs1_addr);
endmodule
