class br_jump_ref;

    // Chọn toán hạng đã forward. ok = 0 nếu sel không hợp lệ với toán hạng đó
    function logic [XLEN-1:0] pick(for_sel_e sel, for_sel_e id_sel, logic [XLEN-1:0] id_data, br_jump_txn txn,
                                   logic [XLEN-1:0] bad);
        if (sel == id_sel) return id_data;
        case (sel)
            RD_DATA_EX:  return txn.alu_ex;
            RD_DATA_MEM: return txn.alu_mem;
            RD_DATA_WB:  return txn.alu_wb;
            default:     return bad;
        endcase
    endfunction

    function void predict(br_jump_txn txn);
        logic [XLEN-1:0] a, b, rs1, sum;
        int  sa, sb;
        bit  cond;

        a  = pick(txn.for_id_a, RS1_DATA_ID, txn.rs1_data, txn, '0);
        b  = pick(txn.for_id_b, RS2_DATA_ID, txn.rs2_data, txn, '0);
        sa = a;
        sb = b;

        case (txn.f3)
            F3_000:  cond = (a == b);       // BEQ
            F3_001:  cond = (a != b);       // BNE
            F3_100:  cond = (sa < sb);      // BLT
            F3_101:  cond = (sa >= sb);     // BGE
            F3_110:  cond = (a < b);        // BLTU
            F3_111:  cond = (a >= b);       // BGEU
            default: cond = 0;
        endcase

        // JALR: (rs1 + imm) & ~1. JAL và branch: pc + imm
        rs1 = pick(txn.for_id_a, RS1_DATA_ID, txn.rs1_data, txn, txn.rs1_data);
        sum = (txn.jalr ? rs1 : txn.pc_cur) + txn.imm;
        if (txn.jalr) sum = sum & 32'hFFFF_FFFE;

        txn.expected.compare_a = a;
        txn.expected.compare_b = b;
        txn.expected.br_taken  = txn.br_en && cond;
        txn.expected.addr_a    = txn.jalr ? rs1 : txn.pc_cur;
        txn.expected.addr_b    = txn.imm;
        txn.expected.pc_jump   = sum;
    endfunction
endclass
