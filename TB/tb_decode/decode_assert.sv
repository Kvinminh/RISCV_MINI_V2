`timescale 1ns/1ps
// Gắn trong decode_top, lấy clk và valid từ interface
module decode_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic            clk,
    input logic            valid,
    input logic [XLEN-1:0] ins,
    input decode_s         deco,
    input logic            rs1_used,
    input logic            rs2_used,
    input logic            jump_en
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({ins}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({deco, rs1_used, rs2_used, jump_en}))
        else $error("[AP-2] output co X/Z");

    // AP-3: không bao giờ vừa đọc vừa ghi bộ nhớ
    AP_3_MEM : assert property (!(deco.mem_ctrl.dmem_re && deco.mem_ctrl.dmem_wri))
        else $error("[AP-3] dmem_re va dmem_wri cung = 1, ins=%h", ins);

    // AP-4: store và branch không ghi thanh ghi
    AP_4_NO_WB : assert property ((deco.mem_ctrl.dmem_wri || deco.br_en) |-> !deco.wb_ctrl.reg_en)
        else $error("[AP-4] store/branch nhung reg_en = 1, ins=%h", ins);

    // AP-5: jump_en đúng bằng jal_en | jalr_en, và không bao giờ bật cả hai
    AP_5_JUMP : assert property (jump_en == (deco.jal_en || deco.jalr_en) && !(deco.jal_en && deco.jalr_en))
        else $error("[AP-5] jump_en=%b jal=%b jalr=%b", jump_en, deco.jal_en, deco.jalr_en);

    COV_LOAD : cover property (deco.mem_ctrl.dmem_re);
endmodule
