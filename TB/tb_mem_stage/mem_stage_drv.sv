class mem_stage_drv;
    virtual mem_stage_if.DRV vif;
    mailbox #(mem_stage_txn) gen2drv;
    int num_txn;

    function new(
            virtual mem_stage_if.DRV vif,
            mailbox #(mem_stage_txn) gen2drv,
            int num_txn
    );
        this.vif = vif;
        this.gen2drv = gen2drv;
        this.num_txn = num_txn;
    endfunction

    task reset();
        vif.reg_mem = '0;
        vif.sram_rdata = '0;
        vif.uart_rdata = '0;
    endtask

    task run();
        mem_stage_txn t;
        repeat(num_txn) begin
        gen2drv.get(t);
        @(negedge vif.clk);
            vif.reg_mem = t.reg_mem;
            vif.sram_rdata = t.sram_rdata;
            vif.uart_rdata = t.uart_rdata;
        end
    endtask
endclass