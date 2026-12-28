class if_stage_drv;

    virtual if_stage_if.DRV vif;
    mailbox #(if_stage_txn) gen2drv;

    function new(virtual if_stage_if.DRV vif,
                 mailbox #(if_stage_txn) gen2drv);
        this.vif     = vif;
        this.gen2drv = gen2drv;
    endfunction

    // Đưa interface về trạng thái nghỉ
    // rst_n = 0 được giữ tới txn đầu tiên, nên DUT và ref cùng bắt đầu từ trạng thái reset
    task reset();
        vif.drv_cb.valid <= 1'b0;
        vif.drv_cb.rst_n <= '0;
        vif.drv_cb.stall_pc <= '0;
        vif.drv_cb.jump <= '0;
        vif.drv_cb.ins <= '0;
        repeat (3) @(vif.drv_cb);
    endtask

    // Mỗi clock 1 txn. Driver không cần biết txn là direct hay random
    task run();
        if_stage_txn txn;
        forever begin
            @(vif.drv_cb);     // chờ clock TRƯỚC rồi mới drive, txn đầu không bị rơi
            if (gen2drv.try_get(txn) > 0) begin
                vif.drv_cb.valid <= 1'b1;
                vif.drv_cb.rst_n <= txn.rst_n;
                vif.drv_cb.stall_pc <= txn.stall_pc;
                vif.drv_cb.jump <= txn.jump;
                vif.drv_cb.ins <= txn.ins;
            end
            else vif.drv_cb.valid <= 1'b0;     // hết txn thì nghỉ
        end
    endtask
endclass
