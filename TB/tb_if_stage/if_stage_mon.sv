class if_stage_mon;

    virtual if_stage_if.MON vif;
    mailbox #(if_stage_txn) mon2sb;
    mailbox #(if_stage_txn) mon2cov;

    function new(virtual if_stage_if.MON vif,
                 mailbox #(if_stage_txn) mon2sb,
                 mailbox #(if_stage_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        if_stage_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.rst_n = vif.mon_cb.rst_n;
                txn.stall_pc = vif.mon_cb.stall_pc;
                txn.jump = vif.mon_cb.jump;
                txn.ins = vif.mon_cb.ins;
                txn.out.if_reg = vif.mon_cb.if_reg;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
