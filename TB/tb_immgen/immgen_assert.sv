`timescale 1ns/1ps
// Gắn trong immgen_top, lấy clk và valid từ interface
module immgen_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic            clk,
    input logic            valid,
    input logic [XLEN-1:0] ins,
    input immgen_sel_e     imm_sel,
    input logic [XLEN-1:0] imm_out
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({ins, imm_sel}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({imm_out}))
        else $error("[AP-2] output co X/Z");

    // AP-3: B và J luôn chẵn
    AP_3_EVEN : assert property (imm_sel inside {IMMGEN_B, IMMGEN_J} |-> !imm_out[0])
        else $error("[AP-3] imm B/J le: %h", imm_out);

    // AP-4: U có 12 bit thấp = 0
    AP_4_U_LOW : assert property (imm_sel == IMMGEN_U |-> imm_out[11:0] == '0)
        else $error("[AP-4] imm U sai: %h", imm_out);

    // AP-5: dấu của imm luôn là ins[31]
    AP_5_SIGN : assert property (imm_sel <= IMMGEN_J |-> imm_out[31] == ins[31])
        else $error("[AP-5] sai dau: ins=%h imm=%h", ins, imm_out);

    COV_NEG : cover property (imm_out[31]);
endmodule
