class wb_stage_ref;

    function void predict(wb_stage_txn txn);
        logic [XLEN-1:0] d;

        if      (txn.reg_wb.wb_ctrl.sel_wb == PC4_MEM)   d = txn.reg_wb.pc_4;        // JAL, JALR
        else if (txn.reg_wb.wb_ctrl.sel_wb == ALU_MEM)   d = txn.reg_wb.alu_result;
        else if (txn.reg_wb.wb_ctrl.sel_wb == MEM_RDATA) d = txn.reg_wb.mem_rdata;   // load
        else                                             d = '0;                     // sel không hợp lệ

        txn.expected.wb.reg_en  = txn.reg_wb.wb_ctrl.reg_en;
        txn.expected.wb.rd_addr = txn.reg_wb.rd_addr;       // x0 do regfile chặn, không phải WB
        txn.expected.wb.rd_data = d;
    endfunction
endclass
