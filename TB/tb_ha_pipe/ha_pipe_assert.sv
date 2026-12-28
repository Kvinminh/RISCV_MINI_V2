`timescale 1ns/1ps
// Gắn trong ha_pipe_top, lấy clk và valid từ interface
module ha_pipe_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic            clk,
    input logic            valid,
    input logic            rst_n,
    input riscv_reg_e      rs1_addr,
    input riscv_reg_e      rs2_addr,
    input logic            rs1_used,
    input logic            rs2_used,
    input logic            jump_en,
    input logic            br_en,
    input logic            br_taken,
    input for_info_t       for_info_ex,
    input for_info_t       for_info_mem,
    input logic [XLEN-1:0] pc_next,
    input if_id_reg_t      if_reg,
    input id_ex_reg_t      id_reg,
    input ex_mem_reg_t     ex_reg,
    input mem_wb_reg_t     mem_reg,
    input hzd_ctrl_t       hzd_ctrl,
    input logic [XLEN-1:0] pc_cur,
    input if_id_reg_t      reg_id,
    input id_ex_reg_t      reg_ex,
    input ex_mem_reg_t     reg_mem,
    input mem_wb_reg_t     reg_wb
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({rst_n, rs1_addr, rs2_addr, rs1_used, rs2_used, jump_en, br_en, br_taken, for_info_ex, for_info_mem, pc_next, if_reg, id_reg, ex_reg, mem_reg}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({hzd_ctrl, pc_cur, reg_id, reg_ex, reg_mem, reg_wb}))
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

    // AP-6: stall thì PC và IF/ID giữ nguyên
    AP_6_HOLD : assert property ((rst_n && hzd_ctrl.stall_pc) ##1 rst_n |->
                                 pc_cur == $past(pc_cur) && reg_id == $past(reg_id))
        else $error("[AP-6] stall nhung PC hoac IF/ID doi");

    // AP-7: flush thì thanh ghi về 0
    AP_7_FLUSH_ID : assert property ((rst_n && hzd_ctrl.flush_if_id) ##1 1'b1 |-> reg_id == '0)
        else $error("[AP-7] flush nhung IF/ID khac 0");
    AP_7_FLUSH_EX : assert property ((rst_n && hzd_ctrl.flush_id_ex) ##1 1'b1 |-> reg_ex == '0)
        else $error("[AP-7] flush nhung ID/EX khac 0");

    // AP-8: EX/MEM và MEM/WB luôn nhận input, kể cả khi stall
    AP_8_LATE : assert property (rst_n ##1 rst_n |-> reg_mem == $past(ex_reg) && reg_wb == $past(mem_reg))
        else $error("[AP-8] EX/MEM hoac MEM/WB khong nhan input");

    COV_STALL_JUMP : cover property (rst_n && hzd_ctrl.stall_pc && jump_en);
endmodule
