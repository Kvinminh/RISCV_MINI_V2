class ha_pipe_mon;

    virtual ha_pipe_if.MON vif;
    mailbox #(ha_pipe_txn) mon2sb;
    mailbox #(ha_pipe_txn) mon2cov;

    function new(virtual ha_pipe_if.MON vif,
                 mailbox #(ha_pipe_txn) mon2sb,
                 mailbox #(ha_pipe_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        ha_pipe_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.rst_n = vif.mon_cb.rst_n;
                txn.rs1_addr = vif.mon_cb.rs1_addr;
                txn.rs2_addr = vif.mon_cb.rs2_addr;
                txn.rs1_used = vif.mon_cb.rs1_used;
                txn.rs2_used = vif.mon_cb.rs2_used;
                txn.jump_en = vif.mon_cb.jump_en;
                txn.br_en = vif.mon_cb.br_en;
                txn.br_taken = vif.mon_cb.br_taken;
                txn.for_info_ex = vif.mon_cb.for_info_ex;
                txn.for_info_mem = vif.mon_cb.for_info_mem;
                txn.pc_next = vif.mon_cb.pc_next;
                txn.if_reg = vif.mon_cb.if_reg;
                txn.id_reg = vif.mon_cb.id_reg;
                txn.ex_reg = vif.mon_cb.ex_reg;
                txn.mem_reg = vif.mon_cb.mem_reg;
                txn.out.hzd_ctrl = vif.mon_cb.hzd_ctrl;
                txn.out.pc_cur = vif.mon_cb.pc_cur;
                txn.out.reg_id = vif.mon_cb.reg_id;
                txn.out.reg_ex = vif.mon_cb.reg_ex;
                txn.out.reg_mem = vif.mon_cb.reg_mem;
                txn.out.reg_wb = vif.mon_cb.reg_wb;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
