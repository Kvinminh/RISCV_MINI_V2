class br_jump_drv;

    virtual br_jump_if.DRV vif;
    mailbox #(br_jump_txn) gen2drv;

    function new(virtual br_jump_if.DRV vif,
                 mailbox #(br_jump_txn) gen2drv);
        this.vif     = vif;
        this.gen2drv = gen2drv;
    endfunction

    // Đưa interface về trạng thái nghỉ
    task reset();
        vif.drv_cb.valid <= 1'b0;
        vif.drv_cb.rs1_data <= '0;
        vif.drv_cb.rs2_data <= '0;
        vif.drv_cb.alu_ex <= '0;
        vif.drv_cb.alu_mem <= '0;
        vif.drv_cb.alu_wb <= '0;
        vif.drv_cb.for_id_a <= for_sel_e'(0);
        vif.drv_cb.for_id_b <= for_sel_e'(0);
        vif.drv_cb.f3 <= f3_e'(0);
        vif.drv_cb.br_en <= '0;
        vif.drv_cb.jalr <= '0;
        vif.drv_cb.pc_cur <= '0;
        vif.drv_cb.imm <= '0;
        repeat (3) @(vif.drv_cb);
    endtask

    // Mỗi clock 1 txn. Driver không cần biết txn là direct hay random
    task run();
        br_jump_txn txn;
        forever begin
            @(vif.drv_cb);     // chờ clock TRƯỚC rồi mới drive, txn đầu không bị rơi
            if (gen2drv.try_get(txn) > 0) begin
                vif.drv_cb.valid <= 1'b1;
                vif.drv_cb.rs1_data <= txn.rs1_data;
                vif.drv_cb.rs2_data <= txn.rs2_data;
                vif.drv_cb.alu_ex <= txn.alu_ex;
                vif.drv_cb.alu_mem <= txn.alu_mem;
                vif.drv_cb.alu_wb <= txn.alu_wb;
                vif.drv_cb.for_id_a <= txn.for_id_a;
                vif.drv_cb.for_id_b <= txn.for_id_b;
                vif.drv_cb.f3 <= txn.f3;
                vif.drv_cb.br_en <= txn.br_en;
                vif.drv_cb.jalr <= txn.jalr;
                vif.drv_cb.pc_cur <= txn.pc_cur;
                vif.drv_cb.imm <= txn.imm;
            end
            else vif.drv_cb.valid <= 1'b0;     // hết txn thì nghỉ
        end
    endtask
endclass
