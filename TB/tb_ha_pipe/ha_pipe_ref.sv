class ha_pipe_ref;

    // Trạng thái các thanh ghi pipeline, bắt đầu ở trạng thái reset
    logic [XLEN-1:0] pc_q  = '0;
    if_id_reg_t      id_q  = '0;
    id_ex_reg_t      ex_q  = '0;
    ex_mem_reg_t     mem_q = '0;
    mem_wb_reg_t     wb_q  = '0;

    // rs có được stage phía sau ghi không (x0 không bao giờ tính)
    function bit hit(riscv_reg_e addr, for_info_t info);
        return info.reg_en && (addr != REG_ZERO) && (info.rd_addr == addr);
    endfunction

    // Stall khi: load-use ở EX, hoặc branch/jump ở ID cần kết quả còn ở EX,
    // hoặc cần dữ liệu load còn ở MEM
    function hzd_ctrl_t hazard_ctrl(ha_pipe_txn txn);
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

    function void predict(ha_pipe_txn txn);
        hzd_ctrl_t c;
        c = hazard_ctrl(txn);

        // Reset bất đồng bộ
        if (!txn.rst_n) begin
            pc_q = '0; id_q = '0; ex_q = '0; mem_q = '0; wb_q = '0;
        end

        // Output nhìn thấy TRƯỚC cạnh clock
        txn.expected.hzd_ctrl = c;
        txn.expected.pc_cur   = pc_q;
        txn.expected.reg_id   = id_q;
        txn.expected.reg_ex   = ex_q;
        txn.expected.reg_mem  = mem_q;
        txn.expected.reg_wb   = wb_q;

        // Trạng thái SAU cạnh clock
        if (txn.rst_n) begin
            if (!c.stall_pc) pc_q = txn.pc_next;
            if (c.flush_if_id)       id_q = '0;
            else if (!c.stall_if_id) id_q = txn.if_reg;
            ex_q  = c.flush_id_ex ? '0 : txn.id_reg;
            mem_q = txn.ex_reg;                  // EX/MEM và MEM/WB không bao giờ stall
            wb_q  = txn.mem_reg;
        end
    endfunction
endclass
