class decode_drv;

    virtual decode_if.DRV vif;
    mailbox #(decode_txn) gen2drv;

    function new(virtual decode_if.DRV vif,
                 mailbox #(decode_txn) gen2drv);
        this.vif     = vif;
        this.gen2drv = gen2drv;
    endfunction

    // Đưa interface về trạng thái nghỉ
    task reset();
        vif.drv_cb.valid <= 1'b0;
        vif.drv_cb.ins <= '0;
        repeat (3) @(vif.drv_cb);
    endtask

    // Mỗi clock 1 txn. Driver không cần biết txn là direct hay random
    task run();
        decode_txn txn;
        forever begin
            @(vif.drv_cb);     // chờ clock TRƯỚC rồi mới drive, txn đầu không bị rơi
            if (gen2drv.try_get(txn) > 0) begin
                vif.drv_cb.valid <= 1'b1;
                vif.drv_cb.ins <= txn.ins;
            end
            else vif.drv_cb.valid <= 1'b0;     // hết txn thì nghỉ
        end
    endtask
endclass
