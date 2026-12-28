`timescale 1ns/1ps
// ALU là mạch tổ hợp, không có clk nên không bind thẳng vào alu được.
// Module này được gắn trong tb_alu_top, lấy clk và valid từ interface.
module alu_assert
    import ctrl_pkg::*;
(
    input logic        clk,
    input logic        valid,
    input alu_ctrl_e   alu_ctrl_i,
    input logic [31:0] A,
    input logic [31:0] B,
    input logic [31:0] alu_result_o
);
    // Các phép hợp lệ của ALU
    wire op_hop_le = alu_ctrl_i inside {ALU_ADD, ALU_SUB, ALU_SLL, ALU_XOR,
                                        ALU_SRL, ALU_OR, ALU_AND,
                                        ALU_SLT, ALU_SLTU, ALU_SRA};

    default clocking cb @(posedge clk); endclocking
    default disable iff (valid !== 1'b1);

    // AP-F02-1: input không được có X/Z
    AP_F02_1_NO_XZ_IN : assert property (!$isunknown({alu_ctrl_i, A, B}))
        else $error("[AP-F02-1] input co X/Z: ctrl=%b A=%h B=%h", alu_ctrl_i, A, B);

    // AP-F02-2: phép ngoài enum thì output phải = 0
    AP_F02_2_DEFAULT_ZERO : assert property (!op_hop_le |-> alu_result_o == '0)
        else $error("[AP-F02-2] ctrl=%0d nhung out=%h", alu_ctrl_i, alu_result_o);

    // AP-F02-3: input sạch thì output không được có X/Z
    AP_F02_3_NO_XZ_OUT : assert property (
        !$isunknown({alu_ctrl_i, A, B}) |-> !$isunknown(alu_result_o))
        else $error("[AP-F02-3] output co X/Z: %b", alu_result_o);

    // AP-F02-4: SUB ra 0 khi và chỉ khi A == B (branch/so sánh dựa vào điều này)
    AP_F02_4_SUB_ZERO : assert property (
        alu_ctrl_i == ALU_SUB |-> (alu_result_o == '0) == (A == B))
        else $error("[AP-F02-4] SUB A=%h B=%h out=%h", A, B, alu_result_o);

    // AP-F02-5: SLT/SLTU chỉ được ra 0 hoặc 1
    AP_F02_5_SLT_01 : assert property (
        alu_ctrl_i inside {ALU_SLT, ALU_SLTU} |-> alu_result_o[31:1] == '0)
        else $error("[AP-F02-5] ctrl=%0d out=%h", alu_ctrl_i, alu_result_o);

    // Chứng minh AP-F02-2 và AP-F02-4 có thật sự được kích hoạt
    COV_DEFAULT  : cover property (!op_hop_le);
    COV_SUB_ZERO : cover property (alu_ctrl_i == ALU_SUB && A == B);
endmodule