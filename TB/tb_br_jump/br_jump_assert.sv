`timescale 1ns/1ps
// Gắn trong br_jump_top, lấy clk và valid từ interface
module br_jump_assert
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input logic            clk,
    input logic            valid,
    input logic [XLEN-1:0] rs1_data,
    input logic [XLEN-1:0] rs2_data,
    input logic [XLEN-1:0] alu_ex,
    input logic [XLEN-1:0] alu_mem,
    input logic [XLEN-1:0] alu_wb,
    input for_sel_e        for_id_a,
    input for_sel_e        for_id_b,
    input f3_e             f3,
    input logic            br_en,
    input logic            jalr,
    input logic [XLEN-1:0] pc_cur,
    input logic [XLEN-1:0] imm,
    input logic [XLEN-1:0] compare_a,
    input logic [XLEN-1:0] compare_b,
    input logic            br_taken,
    input logic [XLEN-1:0] addr_a,
    input logic [XLEN-1:0] addr_b,
    input logic [XLEN-1:0] pc_jump
);
    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-1: input không được có X/Z
    AP_1_NO_XZ_IN : assert property (!$isunknown({rs1_data, rs2_data, alu_ex, alu_mem, alu_wb, for_id_a, for_id_b, f3, br_en, jalr, pc_cur, imm}))
        else $error("[AP-1] input co X/Z");

    // AP-2: output không được có X/Z
    AP_2_NO_XZ_OUT : assert property (!$isunknown({compare_a, compare_b, br_taken, addr_a, addr_b, pc_jump}))
        else $error("[AP-2] output co X/Z");

    // AP-3: không phải branch thì không bao giờ taken
    AP_3_NO_BR : assert property (!br_en |-> !br_taken)
        else $error("[AP-3] br_en=0 nhung taken=1");

    // AP-4: đích của JALR luôn chẵn
    AP_4_JALR_EVEN : assert property (jalr |-> !pc_jump[0])
        else $error("[AP-4] JALR dich le: %h", pc_jump);

    // AP-5: BEQ taken khi và chỉ khi hai toán hạng bằng nhau
    AP_5_BEQ : assert property (br_en && f3 == F3_000 |-> br_taken == (compare_a == compare_b))
        else $error("[AP-5] BEQ sai a=%h b=%h", compare_a, compare_b);

    COV_JALR_WB : cover property (jalr && for_id_a == RD_DATA_WB);
endmodule
