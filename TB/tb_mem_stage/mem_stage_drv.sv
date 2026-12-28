class mem_stage_drv;

    virtual mem_stage_if.DRV vif;
    mailbox #(mem_stage_txn) gen2drv;

    function new(virtual mem_stage_if.DRV vif,
                 mailbox #(mem_stage_txn) gen2drv);
        this.vif     = vif;
        this.gen2drv = gen2drv;
    endfunction

    // Đưa interface về trạng thái nghỉ
    task reset();
        vif.drv_cb.valid <= 1'b0;
        vif.drv_cb.reg_mem <= '0;
        vif.drv_cb.sram_rdata <= '0;
        vif.drv_cb.uart_rdata <= '0;
        repeat (3) @(vif.drv_cb);
    endtask

    // Mỗi clock 1 txn. Driver không cần biết txn là direct hay random
    task run();
        mem_stage_txn txn;
        forever begin
            @(vif.drv_cb);     // chờ clock TRƯỚC rồi mới drive, txn đầu không bị rơi
            if (gen2drv.try_get(txn) > 0) begin
                vif.drv_cb.valid <= 1'b1;
                vif.drv_cb.reg_mem <= txn.reg_mem;
                vif.drv_cb.sram_rdata <= txn.sram_rdata;
                vif.drv_cb.uart_rdata <= txn.uart_rdata;
            end
            else vif.drv_cb.valid <= 1'b0;     // hết txn thì nghỉ
        end
    endtask
endclass
