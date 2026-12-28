class sram_uart_mon;

    virtual sram_uart_if.MON vif;
    mailbox #(sram_uart_txn) mon2sb;
    mailbox #(sram_uart_txn) mon2cov;

    function new(virtual sram_uart_if.MON vif,
                 mailbox #(sram_uart_txn) mon2sb,
                 mailbox #(sram_uart_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        sram_uart_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.addr = vif.mon_cb.addr;
                txn.rs2_data = vif.mon_cb.rs2_data;
                txn.mem_wri = vif.mon_cb.mem_wri;
                txn.mask = vif.mon_cb.mask;
                txn.dev_sel = vif.mon_cb.dev_sel;
                txn.out.rdata_raw = vif.mon_cb.rdata_raw;
                txn.out.uart_tx_valid = vif.mon_cb.uart_tx_valid;
                txn.out.uart_tx_data = vif.mon_cb.uart_tx_data;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
