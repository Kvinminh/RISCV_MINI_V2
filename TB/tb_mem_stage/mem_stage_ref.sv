// Ghép từ lsu_store_ref và lsu_load_ref
class mem_stage_ref;

    lsu_store_ref st_m = new();
    lsu_load_ref  ld_m = new();

    function void predict(mem_stage_txn txn);
        lsu_store_txn st = new();
        lsu_load_txn  ld = new();

        st.f3 = txn.reg_mem.f3;  st.addr = txn.reg_mem.alu;  st.rs2_data = txn.reg_mem.rs2_data;
        st.mem_re = txn.reg_mem.mem_ctrl.dmem_re;  st.mem_wri = txn.reg_mem.mem_ctrl.dmem_wri;
        st_m.predict(st);

        ld.f3 = txn.reg_mem.f3;  ld.addr = txn.reg_mem.alu;  ld.extension = txn.reg_mem.extension;
        ld.mem_re = txn.reg_mem.mem_ctrl.dmem_re;  ld.mem_wri = txn.reg_mem.mem_ctrl.dmem_wri;
        ld.sram_rdata = txn.sram_rdata;  ld.uart_rdata = txn.uart_rdata;
        ld_m.predict(ld);

        txn.expected.dev_sel       = st.expected.dev_sel;
        txn.expected.sram_wdata    = st.expected.sram_wdata;
        txn.expected.sram_mask     = st.expected.sram_mask;
        txn.expected.sram_we       = st.expected.sram_we;
        txn.expected.uart_tx_data  = st.expected.uart_tx_data;
        txn.expected.uart_tx_valid = st.expected.uart_tx_valid;

        txn.expected.mem_reg.pc_4       = txn.reg_mem.pc_4;
        txn.expected.mem_reg.alu_result = txn.reg_mem.alu;
        txn.expected.mem_reg.mem_rdata  = ld.expected.mem_rdata;
        txn.expected.mem_reg.rd_addr    = txn.reg_mem.rd_addr;
        txn.expected.mem_reg.wb_ctrl    = txn.reg_mem.wb_ctrl;

        txn.expected.for_mem_reg.rd_addr = txn.reg_mem.rd_addr;
        txn.expected.for_mem_reg.mem_re  = txn.reg_mem.mem_ctrl.dmem_re;
        txn.expected.for_mem_reg.reg_en  = txn.reg_mem.wb_ctrl.reg_en;
    endfunction
endclass
