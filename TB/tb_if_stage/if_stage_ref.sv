class if_stage_ref;

    logic [XLEN-1:0] pc_q = '0;       // thanh ghi PC, bắt đầu ở trạng thái reset

    function void predict(if_stage_txn txn);
        bit taken;

        // Reset bất đồng bộ: có hiệu lực ngay trong chu kỳ này
        if (!txn.rst_n) pc_q = '0;

        // Output nhìn thấy TRƯỚC cạnh clock
        txn.expected.if_reg.pc_cur = pc_q;
        txn.expected.if_reg.pc_4   = pc_q + 32'd4;
        txn.expected.if_reg.ins    = txn.ins;

        // Trạng thái SAU cạnh clock
        taken = txn.jump.jal || txn.jump.jalr || (txn.jump.br_en && txn.jump.br_taken);
        if (txn.rst_n && !txn.stall_pc)
            pc_q = taken ? txn.jump.pc_jump : pc_q + 32'd4;
    endfunction
endclass
