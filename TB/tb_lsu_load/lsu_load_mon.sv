class lsu_load_mon;

    virtual lsu_load_if.MON vif;
    mailbox #(lsu_load_txn) mon2sb;
    mailbox #(lsu_load_txn) mon2cov;

    function new(virtual lsu_load_if.MON vif,
                 mailbox #(lsu_load_txn) mon2sb,
                 mailbox #(lsu_load_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        lsu_load_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.f3 = vif.mon_cb.f3;
                txn.addr = vif.mon_cb.addr;
                txn.mem_re = vif.mon_cb.mem_re;
                txn.mem_wri = vif.mon_cb.mem_wri;
                txn.extension = vif.mon_cb.extension;
                txn.sram_rdata = vif.mon_cb.sram_rdata;
                txn.uart_rdata = vif.mon_cb.uart_rdata;
                txn.out.mask = vif.mon_cb.mask;
                txn.out.dev_sel = vif.mon_cb.dev_sel;
                txn.out.rdata_raw = vif.mon_cb.rdata_raw;
                txn.out.mem_rdata = vif.mon_cb.mem_rdata;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
