class id_stage_drv;

    virtual id_stage_if.DRV vif;
    mailbox #(id_stage_txn) gen2drv;

    function new(virtual id_stage_if.DRV vif,
                 mailbox #(id_stage_txn) gen2drv);
        this.vif     = vif;
        this.gen2drv = gen2drv;
    endfunction

    // Đưa interface về trạng thái nghỉ
    // rst_n = 0 được giữ tới txn đầu tiên, nên DUT và ref cùng bắt đầu từ trạng thái reset
    task reset();
        vif.drv_cb.valid <= 1'b0;
        vif.drv_cb.rst_n <= '0;
        vif.drv_cb.reg_id <= '0;
        vif.drv_cb.wb <= '0;
        vif.drv_cb.for_info_ex <= '0;
        vif.drv_cb.for_info_mem <= '0;
        vif.drv_cb.for_info_wb <= '0;
        vif.drv_cb.alu_ex <= '0;
        vif.drv_cb.alu_mem <= '0;
        vif.drv_cb.alu_wb <= '0;
        repeat (3) @(vif.drv_cb);
    endtask

    // Mỗi clock 1 txn. Driver không cần biết txn là direct hay random
    task run();
        id_stage_txn txn;
        forever begin
            @(vif.drv_cb);     // chờ clock TRƯỚC rồi mới drive, txn đầu không bị rơi
            if (gen2drv.try_get(txn) > 0) begin
                vif.drv_cb.valid <= 1'b1;
                vif.drv_cb.rst_n <= txn.rst_n;
                vif.drv_cb.reg_id <= txn.reg_id;
                vif.drv_cb.wb <= txn.wb;
                vif.drv_cb.for_info_ex <= txn.for_info_ex;
                vif.drv_cb.for_info_mem <= txn.for_info_mem;
                vif.drv_cb.for_info_wb <= txn.for_info_wb;
                vif.drv_cb.alu_ex <= txn.alu_ex;
                vif.drv_cb.alu_mem <= txn.alu_mem;
                vif.drv_cb.alu_wb <= txn.alu_wb;
            end
            else vif.drv_cb.valid <= 1'b0;     // hết txn thì nghỉ
        end
    endtask
endclass
