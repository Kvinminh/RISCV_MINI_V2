// Gom phần còn lại của ID: mux_br_compare + br_compare + mux_addr_jump_adder + addr_jump_pc
// Nối dây giống hệt id_stage.sv
module br_jump
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input  logic [XLEN-1:0] rs1_data,
    input  logic [XLEN-1:0] rs2_data,
    input  logic [XLEN-1:0] alu_ex,
    input  logic [XLEN-1:0] alu_mem,
    input  logic [XLEN-1:0] alu_wb,
    input  for_sel_e        for_id_a,
    input  for_sel_e        for_id_b,
    input  f3_e             f3,
    input  logic            br_en,
    input  logic            jalr,
    input  logic [XLEN-1:0] pc_cur,
    input  logic [XLEN-1:0] imm,
    output logic [XLEN-1:0] compare_a,
    output logic [XLEN-1:0] compare_b,
    output logic            br_taken,
    output logic [XLEN-1:0] addr_a,
    output logic [XLEN-1:0] addr_b,
    output logic [XLEN-1:0] pc_jump
);
    mux_br_compare u_mux_br_compare (
        .rs1_data_i  (rs1_data),
        .rs2_data_i  (rs2_data),
        .alu_ex_i    (alu_ex),
        .alu_mem_i   (alu_mem),
        .alu_wb_i    (alu_wb),
        .for_id_a_i  (for_id_a),
        .for_id_b_i  (for_id_b),
        .compare_a_o (compare_a),
        .compare_b_o (compare_b)
    );

    br_compare u_br_compare (
        .compare_a_i (compare_a),
        .compare_b_i (compare_b),
        .f3_i        (f3),
        .br_en_i     (br_en),
        .br_taken_o  (br_taken)
    );

    mux_addr_jump_adder u_mux_addr_jump_adder (
        .rs1_data_i       (rs1_data),
        .pc_cur_i         (pc_cur),
        .imm_out_i        (imm),
        .jalr_i           (jalr),
        .alu_ex_i         (alu_ex),
        .alu_mem_i        (alu_mem),
        .alu_wb_i         (alu_wb),
        .for_id_a_i       (for_id_a),
        .addr_jump_pc_a_o (addr_a),
        .addr_jump_pc_b_o (addr_b)
    );

    addr_jump_pc u_addr_jump_pc (
        .addr_jump_pc_a_i (addr_a),
        .addr_jump_pc_b_i (addr_b),
        .jalr_i           (jalr),
        .pc_jump_o        (pc_jump)
    );
endmodule
