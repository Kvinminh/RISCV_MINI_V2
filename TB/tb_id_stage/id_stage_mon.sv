class id_stage_mon;

    virtual id_stage_if.MON vif;
    mailbox #(id_stage_txn) mon2sb;
    mailbox #(id_stage_txn) mon2cov;

    function new(virtual id_stage_if.MON vif,
                 mailbox #(id_stage_txn) mon2sb,
                 mailbox #(id_stage_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        id_stage_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.rst_n = vif.mon_cb.rst_n;
                txn.reg_id = vif.mon_cb.reg_id;
                txn.wb = vif.mon_cb.wb;
                txn.for_info_ex = vif.mon_cb.for_info_ex;
                txn.for_info_mem = vif.mon_cb.for_info_mem;
                txn.for_info_wb = vif.mon_cb.for_info_wb;
                txn.alu_ex = vif.mon_cb.alu_ex;
                txn.alu_mem = vif.mon_cb.alu_mem;
                txn.alu_wb = vif.mon_cb.alu_wb;
                txn.out.jump = vif.mon_cb.jump;
                txn.out.hzd_ctrl = vif.mon_cb.hzd_ctrl;
                txn.out.id_reg = vif.mon_cb.id_reg;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
