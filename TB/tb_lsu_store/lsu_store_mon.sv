class lsu_store_mon;

    virtual lsu_store_if.MON vif;
    mailbox #(lsu_store_txn) mon2sb;
    mailbox #(lsu_store_txn) mon2cov;

    function new(virtual lsu_store_if.MON vif,
                 mailbox #(lsu_store_txn) mon2sb,
                 mailbox #(lsu_store_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        lsu_store_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.f3 = vif.mon_cb.f3;
                txn.addr = vif.mon_cb.addr;
                txn.rs2_data = vif.mon_cb.rs2_data;
                txn.mem_re = vif.mon_cb.mem_re;
                txn.mem_wri = vif.mon_cb.mem_wri;
                txn.out.mask = vif.mon_cb.mask;
                txn.out.dev_sel = vif.mon_cb.dev_sel;
                txn.out.sram_wdata = vif.mon_cb.sram_wdata;
                txn.out.sram_mask = vif.mon_cb.sram_mask;
                txn.out.sram_we = vif.mon_cb.sram_we;
                txn.out.uart_tx_data = vif.mon_cb.uart_tx_data;
                txn.out.uart_tx_valid = vif.mon_cb.uart_tx_valid;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
