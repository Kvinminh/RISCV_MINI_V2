class hz_fwd_ref;

    // rs có được stage phía sau ghi không (x0 không bao giờ tính)
    function bit hit(riscv_reg_e addr, for_info_t info);
        return info.reg_en && (addr != REG_ZERO) && (info.rd_addr == addr);
    endfunction

    // Stall khi: load-use ở EX, hoặc branch/jump ở ID cần kết quả còn ở EX,
    // hoặc cần dữ liệu load còn ở MEM
    function hzd_ctrl_t hazard_ctrl(hz_fwd_txn txn);
        hzd_ctrl_t c;
        bit dep_ex, dep_mem, cmp, stall;
        dep_ex  = (txn.rs1_used && hit(txn.rs1_addr, txn.for_info_ex))
               || (txn.rs2_used && hit(txn.rs2_addr, txn.for_info_ex));
        dep_mem = (txn.rs1_used && hit(txn.rs1_addr, txn.for_info_mem))
               || (txn.rs2_used && hit(txn.rs2_addr, txn.for_info_mem));
        cmp     = txn.jump_en || txn.br_en;
        stall   = (dep_ex && (txn.for_info_ex.mem_re || cmp))
               || (dep_mem && txn.for_info_mem.mem_re && cmp);
        c.stall_pc    = stall;
        c.stall_if_id = stall;
        c.flush_id_ex = stall;
        c.flush_if_id = !stall && (txn.jump_en || (txn.br_en && txn.br_taken));
        return c;
    endfunction

    // forward_id: ưu tiên EX > MEM > WB (lệnh mới nhất thắng)
    function for_sel_e fwd_id(riscv_reg_e rs, hz_fwd_txn txn, for_sel_e dflt);
        if (hit(rs, txn.for_info_ex))  return RD_DATA_EX;
        if (hit(rs, txn.for_info_mem)) return RD_DATA_MEM;
        if (hit(rs, txn.for_info_wb))  return RD_DATA_WB;
        return dflt;
    endfunction

    // forward_ex: ưu tiên MEM > WB
    function forward_e fwd_ex(riscv_reg_e rs, hz_fwd_txn txn);
        if (hit(rs, txn.for_info_mem)) return RD_MEM;
        if (hit(rs, txn.for_info_wb))  return RD_WB;
        return RD_EX;
    endfunction

    function void predict(hz_fwd_txn txn);
        txn.expected.hzd_ctrl = hazard_ctrl(txn);
        txn.expected.for_id_a = fwd_id(txn.rs1_addr, txn, RS1_DATA_ID);
        txn.expected.for_id_b = fwd_id(txn.rs2_addr, txn, RS2_DATA_ID);
        txn.expected.for_ex_a = fwd_ex(txn.rs1_addr, txn);
        txn.expected.for_ex_b = fwd_ex(txn.rs2_addr, txn);
    endfunction
endclass
