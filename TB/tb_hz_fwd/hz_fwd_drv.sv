class hz_fwd_drv;

    virtual hz_fwd_if.DRV vif;
    mailbox #(hz_fwd_txn) gen2drv;

    function new(virtual hz_fwd_if.DRV vif,
                 mailbox #(hz_fwd_txn) gen2drv);
        this.vif     = vif;
        this.gen2drv = gen2drv;
    endfunction

    // Đưa interface về trạng thái nghỉ
    task reset();
        vif.drv_cb.valid <= 1'b0;
        vif.drv_cb.rs1_addr <= riscv_reg_e'(0);
        vif.drv_cb.rs2_addr <= riscv_reg_e'(0);
        vif.drv_cb.rs1_used <= '0;
        vif.drv_cb.rs2_used <= '0;
        vif.drv_cb.jump_en <= '0;
        vif.drv_cb.br_en <= '0;
        vif.drv_cb.br_taken <= '0;
        vif.drv_cb.for_info_ex <= '0;
        vif.drv_cb.for_info_mem <= '0;
        vif.drv_cb.for_info_wb <= '0;
        repeat (3) @(vif.drv_cb);
    endtask

    // Mỗi clock 1 txn. Driver không cần biết txn là direct hay random
    task run();
        hz_fwd_txn txn;
        forever begin
            @(vif.drv_cb);     // chờ clock TRƯỚC rồi mới drive, txn đầu không bị rơi
            if (gen2drv.try_get(txn) > 0) begin
                vif.drv_cb.valid <= 1'b1;
                vif.drv_cb.rs1_addr <= txn.rs1_addr;
                vif.drv_cb.rs2_addr <= txn.rs2_addr;
                vif.drv_cb.rs1_used <= txn.rs1_used;
                vif.drv_cb.rs2_used <= txn.rs2_used;
                vif.drv_cb.jump_en <= txn.jump_en;
                vif.drv_cb.br_en <= txn.br_en;
                vif.drv_cb.br_taken <= txn.br_taken;
                vif.drv_cb.for_info_ex <= txn.for_info_ex;
                vif.drv_cb.for_info_mem <= txn.for_info_mem;
                vif.drv_cb.for_info_wb <= txn.for_info_wb;
            end
            else vif.drv_cb.valid <= 1'b0;     // hết txn thì nghỉ
        end
    endtask
endclass
