class ha_pipe_drv;

    virtual ha_pipe_if.DRV vif;
    mailbox #(ha_pipe_txn) gen2drv;

    function new(virtual ha_pipe_if.DRV vif,
                 mailbox #(ha_pipe_txn) gen2drv);
        this.vif     = vif;
        this.gen2drv = gen2drv;
    endfunction

    // Đưa interface về trạng thái nghỉ
    // rst_n = 0 được giữ tới txn đầu tiên, nên DUT và ref cùng bắt đầu từ trạng thái reset
    task reset();
        vif.drv_cb.valid <= 1'b0;
        vif.drv_cb.rst_n <= '0;
        vif.drv_cb.rs1_addr <= riscv_reg_e'(0);
        vif.drv_cb.rs2_addr <= riscv_reg_e'(0);
        vif.drv_cb.rs1_used <= '0;
        vif.drv_cb.rs2_used <= '0;
        vif.drv_cb.jump_en <= '0;
        vif.drv_cb.br_en <= '0;
        vif.drv_cb.br_taken <= '0;
        vif.drv_cb.for_info_ex <= '0;
        vif.drv_cb.for_info_mem <= '0;
        vif.drv_cb.pc_next <= '0;
        vif.drv_cb.if_reg <= '0;
        vif.drv_cb.id_reg <= '0;
        vif.drv_cb.ex_reg <= '0;
        vif.drv_cb.mem_reg <= '0;
        repeat (3) @(vif.drv_cb);
    endtask

    // Mỗi clock 1 txn. Driver không cần biết txn là direct hay random
    task run();
        ha_pipe_txn txn;
        forever begin
            @(vif.drv_cb);     // chờ clock TRƯỚC rồi mới drive, txn đầu không bị rơi
            if (gen2drv.try_get(txn) > 0) begin
                vif.drv_cb.valid <= 1'b1;
                vif.drv_cb.rst_n <= txn.rst_n;
                vif.drv_cb.rs1_addr <= txn.rs1_addr;
                vif.drv_cb.rs2_addr <= txn.rs2_addr;
                vif.drv_cb.rs1_used <= txn.rs1_used;
                vif.drv_cb.rs2_used <= txn.rs2_used;
                vif.drv_cb.jump_en <= txn.jump_en;
                vif.drv_cb.br_en <= txn.br_en;
                vif.drv_cb.br_taken <= txn.br_taken;
                vif.drv_cb.for_info_ex <= txn.for_info_ex;
                vif.drv_cb.for_info_mem <= txn.for_info_mem;
                vif.drv_cb.pc_next <= txn.pc_next;
                vif.drv_cb.if_reg <= txn.if_reg;
                vif.drv_cb.id_reg <= txn.id_reg;
                vif.drv_cb.ex_reg <= txn.ex_reg;
                vif.drv_cb.mem_reg <= txn.mem_reg;
            end
            else vif.drv_cb.valid <= 1'b0;     // hết txn thì nghỉ
        end
    endtask
endclass
