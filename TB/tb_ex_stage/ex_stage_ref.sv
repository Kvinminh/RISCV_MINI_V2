// Phần tính ALU dùng lại alu_ref của tb_alu
class ex_stage_ref;

    alu_ref alu_m;

    function new();
        alu_m = new();
        alu_m.co_slt_sra = 0;      // RTL chưa làm SLT/SLTU/SRA. Làm xong thì đổi thành 1
    endfunction

    // Toán hạng sau forward: MEM thắng WB, x0 không forward
    function logic [XLEN-1:0] fwd(riscv_reg_e rs, logic [XLEN-1:0] data, ex_stage_txn txn);
        if (rs == REG_ZERO) return data;
        if (txn.for_info_mem.reg_en && txn.for_info_mem.rd_addr == rs) return txn.alu_mem;
        if (txn.for_info_wb.reg_en  && txn.for_info_wb.rd_addr  == rs) return txn.alu_wb;
        return data;
    endfunction

    // Phép ALU theo bảng RV32I. ADDI không bao giờ thành SUB
    function alu_ctrl_e op_of(id_ex_reg_t r);
        if (r.ex_ctrl.alu_op == ALU_ADD_SUB) return ALU_ADD;
        case (r.f3)
            F3_000: return (r.ex_ctrl.alu_op == ALU_RTYPE && r.f7_5) ? ALU_SUB : ALU_ADD;
            F3_001: return ALU_SLL;
            F3_010: return ALU_SLT;
            F3_011: return ALU_SLTU;
            F3_100: return ALU_XOR;
            F3_101: return r.f7_5 ? ALU_SRA : ALU_SRL;
            F3_110: return ALU_OR;
            default: return ALU_AND;
        endcase
    endfunction

    function void predict(ex_stage_txn txn);
        alu_txn          a = new();
        logic [XLEN-1:0] rs1, rs2;

        rs1 = fwd(txn.reg_ex.rs1_addr, txn.reg_ex.rs1_data, txn);
        rs2 = fwd(txn.reg_ex.rs2_addr, txn.reg_ex.rs2_data, txn);

        a.alu_ctrl = op_of(txn.reg_ex);
        case (txn.reg_ex.ex_ctrl.sel_a)
            PC_CUR_EX: a.A = txn.reg_ex.pc_cur;
            ZERO_EX:   a.A = '0;
            default:   a.A = rs1;
        endcase
        a.B = (txn.reg_ex.ex_ctrl.sel_b == IMM_EX) ? txn.reg_ex.imm_out : rs2;
        alu_m.predict(a);

        txn.expected.alu_ctrl         = a.alu_ctrl;
        txn.expected.A                = a.A;
        txn.expected.B                = a.B;
        txn.expected.ex_reg.f3        = txn.reg_ex.f3;
        txn.expected.ex_reg.pc_4      = txn.reg_ex.pc_4;
        txn.expected.ex_reg.alu       = a.expected_alu;
        txn.expected.ex_reg.rs2_data  = rs2;             // dữ liệu store, cũng phải forward
        txn.expected.ex_reg.rd_addr   = txn.reg_ex.rd_addr;
        txn.expected.ex_reg.extension = txn.reg_ex.extension;
        txn.expected.ex_reg.mem_ctrl  = txn.reg_ex.mem_ctrl;
        txn.expected.ex_reg.wb_ctrl   = txn.reg_ex.wb_ctrl;
    endfunction
endclass
