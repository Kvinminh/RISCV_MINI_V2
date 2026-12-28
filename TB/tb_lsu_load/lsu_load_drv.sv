class lsu_load_drv;

    virtual lsu_load_if.DRV vif;
    mailbox #(lsu_load_txn) gen2drv;

    function new(virtual lsu_load_if.DRV vif,
                 mailbox #(lsu_load_txn) gen2drv);
        this.vif     = vif;
        this.gen2drv = gen2drv;
    endfunction

    // Đưa interface về trạng thái nghỉ
    task reset();
        vif.drv_cb.valid <= 1'b0;
        vif.drv_cb.f3 <= f3_e'(0);
        vif.drv_cb.addr <= '0;
        vif.drv_cb.mem_re <= '0;
        vif.drv_cb.mem_wri <= '0;
        vif.drv_cb.extension <= '0;
        vif.drv_cb.sram_rdata <= '0;
        vif.drv_cb.uart_rdata <= '0;
        repeat (3) @(vif.drv_cb);
    endtask

    // Mỗi clock 1 txn. Driver không cần biết txn là direct hay random
    task run();
        lsu_load_txn txn;
        forever begin
            @(vif.drv_cb);     // chờ clock TRƯỚC rồi mới drive, txn đầu không bị rơi
            if (gen2drv.try_get(txn) > 0) begin
                vif.drv_cb.valid <= 1'b1;
                vif.drv_cb.f3 <= txn.f3;
                vif.drv_cb.addr <= txn.addr;
                vif.drv_cb.mem_re <= txn.mem_re;
                vif.drv_cb.mem_wri <= txn.mem_wri;
                vif.drv_cb.extension <= txn.extension;
                vif.drv_cb.sram_rdata <= txn.sram_rdata;
                vif.drv_cb.uart_rdata <= txn.uart_rdata;
            end
            else vif.drv_cb.valid <= 1'b0;     // hết txn thì nghỉ
        end
    endtask
endclass
