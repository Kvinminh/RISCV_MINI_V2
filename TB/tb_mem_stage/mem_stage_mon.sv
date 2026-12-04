class mem_stage_mon;
    virtual mem_stage_if.MON vif;
    mailbox #(mem_stage_txn ) mon2sb;
    mailbox #(mem_stage_txn ) mon2cov;
    int num_txn;

    function new(
        virtual mem_stage_if.MON vif,
        mailbox #(mem_stage_txn ) mon2sb,
        mailbox #(mem_stage_txn ) mon2cov,
        int num_txn
    );
        this.vif = vif;
        this.mon2sb = mon2sb;
        this.mon2cov = mon2cov;
        this.num_txn = num_txn;
    endfunction

    task run();
        mem_stage_txn txn;
        repeat (num_txn) begin
            @(posedge vif.clk) #1;
            txn = new();

            // ---- Input (tín hiệu đưa vào DUT) ----
            txn.reg_mem    = vif.reg_mem;
            txn.sram_rdata = vif.sram_rdata;
            txn.uart_rdata = vif.uart_rdata;

            // ---- Output (quan sát từ DUT) ----
            txn.dev_sel        = vif.dev_sel;
            txn.mem_reg        = vif.mem_reg;
            txn.for_mem_reg    = vif.for_mem_reg;
            txn.sram_wdata     = vif.sram_wdata;
            txn.sram_mask      = vif.sram_mask;
            txn.sram_we        = vif.sram_we;
            txn.uart_tx_data   = vif.uart_tx_data;
            txn.uart_tx_valid  = vif.uart_tx_valid;
            txn.mask           = vif.mask;
            txn.mem_rdata_raw  = vif.mem_rdata_raw;
            txn.mem_rdata      = vif.mem_rdata;

            mon2sb.put(txn);
            mon2cov.put(txn);
        end
    endtask
endclass
