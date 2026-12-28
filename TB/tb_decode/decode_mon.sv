class decode_mon;

    virtual decode_if.MON vif;
    mailbox #(decode_txn) mon2sb;
    mailbox #(decode_txn) mon2cov;

    function new(virtual decode_if.MON vif,
                 mailbox #(decode_txn) mon2sb,
                 mailbox #(decode_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        decode_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.ins = vif.mon_cb.ins;
                txn.out.deco = vif.mon_cb.deco;
                txn.out.rs1_used = vif.mon_cb.rs1_used;
                txn.out.rs2_used = vif.mon_cb.rs2_used;
                txn.out.jump_en = vif.mon_cb.jump_en;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
