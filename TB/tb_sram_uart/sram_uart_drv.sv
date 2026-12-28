class sram_uart_drv;

    virtual sram_uart_if.DRV vif;
    mailbox #(sram_uart_txn) gen2drv;

    function new(virtual sram_uart_if.DRV vif,
                 mailbox #(sram_uart_txn) gen2drv);
        this.vif     = vif;
        this.gen2drv = gen2drv;
    endfunction

    // Đưa interface về trạng thái nghỉ
    task reset();
        vif.drv_cb.valid <= 1'b0;
        vif.drv_cb.addr <= '0;
        vif.drv_cb.rs2_data <= '0;
        vif.drv_cb.mem_wri <= '0;
        vif.drv_cb.mask <= '0;
        vif.drv_cb.dev_sel <= dev_sel_e'(0);
        repeat (3) @(vif.drv_cb);
    endtask

    // Mỗi clock 1 txn. Driver không cần biết txn là direct hay random
    task run();
        sram_uart_txn txn;
        forever begin
            @(vif.drv_cb);     // chờ clock TRƯỚC rồi mới drive, txn đầu không bị rơi
            if (gen2drv.try_get(txn) > 0) begin
                vif.drv_cb.valid <= 1'b1;
                vif.drv_cb.addr <= txn.addr;
                vif.drv_cb.rs2_data <= txn.rs2_data;
                vif.drv_cb.mem_wri <= txn.mem_wri;
                vif.drv_cb.mask <= txn.mask;
                vif.drv_cb.dev_sel <= txn.dev_sel;
            end
            else vif.drv_cb.valid <= 1'b0;     // hết txn thì nghỉ
        end
    endtask
endclass
