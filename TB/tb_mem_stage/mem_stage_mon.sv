class mem_stage_mon;

    virtual mem_stage_if.MON vif;
    mailbox #(mem_stage_txn) mon2sb;
    mailbox #(mem_stage_txn) mon2cov;

    function new(virtual mem_stage_if.MON vif,
                 mailbox #(mem_stage_txn) mon2sb,
                 mailbox #(mem_stage_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        mem_stage_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.reg_mem = vif.mon_cb.reg_mem;
                txn.sram_rdata = vif.mon_cb.sram_rdata;
                txn.uart_rdata = vif.mon_cb.uart_rdata;
                txn.out.dev_sel = vif.mon_cb.dev_sel;
                txn.out.mem_reg = vif.mon_cb.mem_reg;
                txn.out.for_mem_reg = vif.mon_cb.for_mem_reg;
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
