class alu_drv;

    virtual alu_if.DRV vif;
    mailbox #(alu_txn) gen2drv;

    function new(virtual alu_if.DRV vif,
                 mailbox #(alu_txn) gen2drv);
        this.vif     = vif;
        this.gen2drv = gen2drv;
    endfunction

    // Đưa interface về trạng thái nghỉ
    task reset();
        vif.drv_cb.valid    <= 1'b0;
        vif.drv_cb.alu_ctrl <= ALU_ADD;
        vif.drv_cb.A        <= '0;
        vif.drv_cb.B        <= '0;
        repeat (3) @(vif.drv_cb);
    endtask

    // Mỗi clock 1 txn. Driver không cần biết txn là direct hay random
    task run();
        alu_txn txn;
        forever begin
            @(vif.drv_cb);     // chờ clock TRƯỚC rồi mới drive, txn đầu không bị rơi
            if (gen2drv.try_get(txn) > 0) begin
                vif.drv_cb.valid    <= 1'b1;
                vif.drv_cb.alu_ctrl <= txn.alu_ctrl;
                vif.drv_cb.A        <= txn.A;
                vif.drv_cb.B        <= txn.B;
            end
            else vif.drv_cb.valid <= 1'b0;     // hết txn thì nghỉ
        end
    endtask
endclass