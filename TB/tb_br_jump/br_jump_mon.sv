class br_jump_mon;

    virtual br_jump_if.MON vif;
    mailbox #(br_jump_txn) mon2sb;
    mailbox #(br_jump_txn) mon2cov;

    function new(virtual br_jump_if.MON vif,
                 mailbox #(br_jump_txn) mon2sb,
                 mailbox #(br_jump_txn) mon2cov);
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
    endfunction

    // Chỉ quan sát, không bao giờ gán tín hiệu
    task run();
        br_jump_txn txn;
        forever begin
            @(vif.mon_cb);
            if (vif.mon_cb.valid === 1'b1) begin
                txn = new();
                txn.rs1_data = vif.mon_cb.rs1_data;
                txn.rs2_data = vif.mon_cb.rs2_data;
                txn.alu_ex = vif.mon_cb.alu_ex;
                txn.alu_mem = vif.mon_cb.alu_mem;
                txn.alu_wb = vif.mon_cb.alu_wb;
                txn.for_id_a = vif.mon_cb.for_id_a;
                txn.for_id_b = vif.mon_cb.for_id_b;
                txn.f3 = vif.mon_cb.f3;
                txn.br_en = vif.mon_cb.br_en;
                txn.jalr = vif.mon_cb.jalr;
                txn.pc_cur = vif.mon_cb.pc_cur;
                txn.imm = vif.mon_cb.imm;
                txn.out.compare_a = vif.mon_cb.compare_a;
                txn.out.compare_b = vif.mon_cb.compare_b;
                txn.out.br_taken = vif.mon_cb.br_taken;
                txn.out.addr_a = vif.mon_cb.addr_a;
                txn.out.addr_b = vif.mon_cb.addr_b;
                txn.out.pc_jump = vif.mon_cb.pc_jump;

                mon2sb.put(txn);
                mon2cov.put(txn.clone());
            end
        end
    endtask
endclass
