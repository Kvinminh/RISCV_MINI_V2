class ex_stage_mon;

    virtual ex_stage_if.MON vif;
    mailbox #(ex_stage_txn) mon2sb;
    mailbox #(ex_stage_txn) mon2cov;

    function new(virtual ex_stage_if.MON vif,
                 mailbox #(ex_stage_txn) mon2sb,
                 mailbox #(ex_stage_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        ex_stage_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.reg_ex = vif.mon_cb.reg_ex;
                txn.for_info_mem = vif.mon_cb.for_info_mem;
                txn.for_info_wb = vif.mon_cb.for_info_wb;
                txn.alu_mem = vif.mon_cb.alu_mem;
                txn.alu_wb = vif.mon_cb.alu_wb;
                txn.out.alu_ctrl = vif.mon_cb.alu_ctrl;
                txn.out.A = vif.mon_cb.A;
                txn.out.B = vif.mon_cb.B;
                txn.out.ex_reg = vif.mon_cb.ex_reg;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
