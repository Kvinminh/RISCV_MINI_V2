`timescale 1ns/1ps
// Gắn trong hz_fwd_top, lấy clk và valid từ interface
module hz_fwd_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic       clk,
    input logic       valid,
    input riscv_reg_e rs1_addr,
    input riscv_reg_e rs2_addr,
    input logic       rs1_used,
    input logic       rs2_used,
    input logic       jump_en,
    input logic       br_en,
    input logic       br_taken,
    input for_info_t  for_info_ex,
    input for_info_t  for_info_mem,
    input for_info_t  for_info_wb,
    input hzd_ctrl_t  hzd_ctrl,
    input for_sel_e   for_id_a,
    input for_sel_e   for_id_b,
    input forward_e   for_ex_a,
    input forward_e   for_ex_b
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({rs1_addr, rs2_addr, rs1_used, rs2_used, jump_en, br_en, br_taken, for_info_ex, for_info_mem, for_info_wb}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({hzd_ctrl, for_id_a, for_id_b, for_ex_a, for_ex_b}))
        else $error("[AP-2] output co X/Z");

    // AP-3: stall thì PC, IF/ID đứng và ID/EX bị chèn bubble cùng lúc
    AP_3_STALL : assert property ({hzd_ctrl.stall_pc, hzd_ctrl.stall_if_id, hzd_ctrl.flush_id_ex} inside {3'b000, 3'b111})
        else $error("[AP-3] stall khong dong bo: %b", hzd_ctrl);

    // AP-4: không bao giờ vừa stall vừa flush IF/ID
    AP_4_EXCL : assert property (!(hzd_ctrl.stall_if_id && hzd_ctrl.flush_if_id))
        else $error("[AP-4] stall va flush IF/ID cung = 1");

    // AP-5: flush IF/ID đúng khi có nhảy và không stall
    AP_5_FLUSH : assert property (hzd_ctrl.flush_if_id == ((jump_en || (br_en && br_taken)) && !hzd_ctrl.stall_pc))
        else $error("[AP-5] flush sai: jump=%b br=%b taken=%b hzd=%b", jump_en, br_en, br_taken, hzd_ctrl);

    // AP-6: x0 không bao giờ được forward
    AP_6_X0_A : assert property (rs1_addr == REG_ZERO |-> for_id_a == RS1_DATA_ID && for_ex_a == RD_EX)
        else $error("[AP-6] forward x0 cho rs1");
    AP_6_X0_B : assert property (rs2_addr == REG_ZERO |-> for_id_b == RS2_DATA_ID && for_ex_b == RD_EX)
        else $error("[AP-6] forward x0 cho rs2");

    COV_FWD_WB : cover property (for_id_a == RD_DATA_WB);
endmodule
