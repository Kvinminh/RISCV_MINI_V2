module alu_ctrl
import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;
(
    input  alu_op_e     alu_op_i,
    input  logic [2:0]  f3_i,
    input  logic        f7_5_i,
    output alu_ctrl_e   alu_ctrl_o
);

    always_comb begin
        alu_ctrl_o = ALU_ADD; // default an toàn

        unique case (alu_op_i)

            // Load, Store, JAL, JALR, AUIPC, LUI -> luôn cộng địa chỉ/toán hạng
            ALU_ADD_SUB: begin
                alu_ctrl_o = ALU_ADD;
            end

            // R-type: cần f3 + f7[5]
            ALU_RTYPE: begin
                unique case (f3_i)
                    F3_000: alu_ctrl_o = alu_ctrl_e'(f7_5_i ? ALU_SUB : ALU_ADD); // ADD/SUB
                    F3_001: alu_ctrl_o = ALU_SLL;                                 // SLL
                    F3_010: alu_ctrl_o = ALU_SLT;                                 // SLT
                    F3_011: alu_ctrl_o = ALU_SLTU;                                // SLTU
                    F3_100: alu_ctrl_o = ALU_XOR;                                 // XOR
                    F3_101: alu_ctrl_o = alu_ctrl_e'(f7_5_i ? ALU_SRA : ALU_SRL); // SRL/SRA
                    F3_110: alu_ctrl_o = ALU_OR;                                  // OR
                    F3_111: alu_ctrl_o = ALU_AND;                                 // AND
                    default: alu_ctrl_o = ALU_ADD;
                endcase
            end

            // I-type ALU: f7[5] chỉ xét khi f3 = 101 (SRLI/SRAI)
            ALU_ITYPE: begin
                unique case (f3_i)
                    F3_000: alu_ctrl_o = ALU_ADD;                                 // ADDI
                    F3_001: alu_ctrl_o = ALU_SLL;                                 // SLLI
                    F3_010: alu_ctrl_o = ALU_SLT;                                 // SLTI
                    F3_011: alu_ctrl_o = ALU_SLTU;                                // SLTIU
                    F3_100: alu_ctrl_o = ALU_XOR;                                 // XORI
                    F3_101: alu_ctrl_o = alu_ctrl_e'(f7_5_i ? ALU_SRA : ALU_SRL); // SRLI/SRAI
                    F3_110: alu_ctrl_o = ALU_OR;                                  // ORI
                    F3_111: alu_ctrl_o = ALU_AND;                                 // ANDI
                    default: alu_ctrl_o = ALU_ADD;
                endcase
            end

            default: alu_ctrl_o = ALU_ADD;
        endcase
    end

endmodule