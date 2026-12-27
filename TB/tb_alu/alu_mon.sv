class alu_mon;

    virtual alu_if.MON vif;
    mailbox #(alu_txn) mon2sb;
    mailbox #(alu_txn) mon2cov;

    function new(virtual alu_if.MON vif,
                 mailbox #(alu_txn) mon2sb,
                 mailbox #(alu_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        alu_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.alu_ctrl = vif.mon_cb.alu_ctrl;
                txn.A        = vif.mon_cb.A;
                txn.B        = vif.mon_cb.B;
                txn.alu      = vif.mon_cb.alu;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass