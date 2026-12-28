class hz_fwd_mon;

    virtual hz_fwd_if.MON vif;
    mailbox #(hz_fwd_txn) mon2sb;
    mailbox #(hz_fwd_txn) mon2cov;

    function new(virtual hz_fwd_if.MON vif,
                 mailbox #(hz_fwd_txn) mon2sb,
                 mailbox #(hz_fwd_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        hz_fwd_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.rs1_addr = vif.mon_cb.rs1_addr;
                txn.rs2_addr = vif.mon_cb.rs2_addr;
                txn.rs1_used = vif.mon_cb.rs1_used;
                txn.rs2_used = vif.mon_cb.rs2_used;
                txn.jump_en = vif.mon_cb.jump_en;
                txn.br_en = vif.mon_cb.br_en;
                txn.br_taken = vif.mon_cb.br_taken;
                txn.for_info_ex = vif.mon_cb.for_info_ex;
                txn.for_info_mem = vif.mon_cb.for_info_mem;
                txn.for_info_wb = vif.mon_cb.for_info_wb;
                txn.out.hzd_ctrl = vif.mon_cb.hzd_ctrl;
                txn.out.for_id_a = vif.mon_cb.for_id_a;
                txn.out.for_id_b = vif.mon_cb.for_id_b;
                txn.out.for_ex_a = vif.mon_cb.for_ex_a;
                txn.out.for_ex_b = vif.mon_cb.for_ex_b;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
