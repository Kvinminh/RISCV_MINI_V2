`timescale 1ns/1ps
// Gắn trong if_stage_top, lấy clk và valid từ interface
module if_stage_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic            clk,
    input logic            valid,
    input logic            rst_n,
    input logic            stall_pc,
    input jump_t           jump,
    input logic [XLEN-1:0] ins,
    input if_id_reg_t      if_reg
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({rst_n, stall_pc, jump, ins}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({if_reg}))
        else $error("[AP-2] output co X/Z");

    // AP-3: pc_4 luôn bằng pc_cur + 4
    AP_3_PC4 : assert property (if_reg.pc_4 == if_reg.pc_cur + 32'd4)
        else $error("[AP-3] pc_cur=%h pc_4=%h", if_reg.pc_cur, if_reg.pc_4);

    // AP-4: reset thì PC = 0 ngay
    AP_4_RESET : assert property (!rst_n |-> if_reg.pc_cur == '0)
        else $error("[AP-4] reset nhung pc=%h", if_reg.pc_cur);

    // AP-5: stall thì PC giữ nguyên
    AP_5_STALL : assert property ((rst_n && stall_pc) ##1 rst_n |-> if_reg.pc_cur == $past(if_reg.pc_cur))
        else $error("[AP-5] stall nhung PC doi thanh %h", if_reg.pc_cur);

    COV_STALL_JUMP : cover property (rst_n && stall_pc && (jump.jal || jump.jalr));
endmodule
