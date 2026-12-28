class immgen_mon;

    virtual immgen_if.MON vif;
    mailbox #(immgen_txn) mon2sb;
    mailbox #(immgen_txn) mon2cov;

    function new(virtual immgen_if.MON vif,
                 mailbox #(immgen_txn) mon2sb,
                 mailbox #(immgen_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        immgen_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.ins = vif.mon_cb.ins;
                txn.imm_sel = vif.mon_cb.imm_sel;
                txn.out.imm_out = vif.mon_cb.imm_out;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
