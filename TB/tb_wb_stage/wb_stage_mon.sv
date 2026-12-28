class wb_stage_mon;

    virtual wb_stage_if.MON vif;
    mailbox #(wb_stage_txn) mon2sb;
    mailbox #(wb_stage_txn) mon2cov;

    function new(virtual wb_stage_if.MON vif,
                 mailbox #(wb_stage_txn) mon2sb,
                 mailbox #(wb_stage_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        wb_stage_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.reg_wb = vif.mon_cb.reg_wb;
                txn.out.wb = vif.mon_cb.wb;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
