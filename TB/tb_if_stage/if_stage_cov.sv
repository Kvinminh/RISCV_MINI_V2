class if_stage_cov;

    mailbox #(if_stage_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-01: loại điều khiển PC, có stall hay không
    covergroup cg_ctrl with function sample(if_stage_txn txn);
        option.per_instance = 1;
        cp_rst : coverpoint txn.rst_n { bins reset = {0}; bins run = {1}; }
        cp_stall : coverpoint txn.stall_pc iff (txn.rst_n) { bins no = {0}; bins yes = {1}; }
        cp_kind : coverpoint {txn.jump.jal, txn.jump.jalr, txn.jump.br_en, txn.jump.br_taken} iff (txn.rst_n) {
            bins none      = {4'b0000};
            bins taken_only = {4'b0001};              // br_taken nhưng không phải branch
            bins jal       = {4'b1000, 4'b1001};
            bins jalr      = {4'b0100, 4'b0101};
            bins br_nt     = {4'b0010};
            bins br_taken  = {4'b0011};
        }
        x_kind_stall : cross cp_kind, cp_stall;
    endgroup

    // CG-02: vùng giá trị của PC hiện tại
    covergroup cg_pc with function sample(if_stage_txn txn);
        option.per_instance = 1;
        cp_pc : coverpoint txn.out.if_reg.pc_cur {
            bins zero      = {32'h0};
            bins small_pos = {[32'h4:32'hFF]};
            bins mid_pos   = {[32'h100:32'h7FFF_FFFB]};
            bins max_pos   = {32'h7FFF_FFFC};
            bins min_neg   = {32'h8000_0000};
            bins mid_neg   = {[32'h8000_0001:32'hFFFF_FEFF]};
            bins small_neg = {[32'hFFFF_FF00:32'hFFFF_FFFB]};
            bins last      = {32'hFFFF_FFFC};          // pc_4 quay về 0
        }
    endgroup

    // CG-03: địa chỉ nhảy theo từng loại lệnh
    covergroup cg_jump_addr with function sample(if_stage_txn txn);
        option.per_instance = 1;
        cp_src : coverpoint {txn.jump.jal, txn.jump.jalr, txn.jump.br_en}
            iff (txn.rst_n && !txn.stall_pc && (txn.jump.br_taken || !txn.jump.br_en)) {
            bins jal = {3'b100}; bins jalr = {3'b010}; bins br = {3'b001};
        }
        cp_addr : coverpoint txn.jump.pc_jump {
            bins zero = {32'h0};
            bins pos  = {[32'h4:32'h7FFF_FFFB]};
            bins max_pos = {32'h7FFF_FFFC};
            bins neg  = {[32'h8000_0000:32'hFFFF_FFFB]};
            bins last = {32'hFFFF_FFFC};
        }
        x_src_addr : cross cp_src, cp_addr;
    endgroup

    function new(mailbox #(if_stage_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_ctrl = new();
        cg_pc = new();
        cg_jump_addr = new();
    endfunction

    function void sample_all(if_stage_txn txn);
        cg_ctrl.sample(txn);
        cg_pc.sample(txn);
        cg_jump_addr.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        if_stage_txn txn;
        forever begin
            mon2cov.get(txn);
            sample_all(txn);
        end
    endtask

    function void report();
        real   c[3];
        string names[3];
        real   total;

        names[0] = "cg_ctrl"; c[0] = cg_ctrl.get_inst_coverage();
        names[1] = "cg_pc"; c[1] = cg_pc.get_inst_coverage();
        names[2] = "cg_jump_addr"; c[2] = cg_jump_addr.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          IF_STAGE FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 3; i++) begin
            $display("  IF_STAGE-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 3.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
