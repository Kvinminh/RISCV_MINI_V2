class br_jump_cov;

    mailbox #(br_jump_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-01: branch theo f3 và quan hệ giữa hai toán hạng
    covergroup cg_branch with function sample(br_jump_txn txn);
        option.per_instance = 1;
        cp_f3 : coverpoint txn.f3 iff (txn.br_en) {
            bins beq = {F3_000}; bins bne = {F3_001}; bins blt = {F3_100};
            bins bge = {F3_101}; bins bltu = {F3_110}; bins bgeu = {F3_111};
        }
        cp_taken : coverpoint txn.out.br_taken iff (txn.br_en) { bins no = {0}; bins yes = {1}; }
        // {bằng nhau, nhỏ hơn có dấu, nhỏ hơn không dấu}
        cp_rel : coverpoint {txn.out.compare_a == txn.out.compare_b,
                             $signed(txn.out.compare_a) < $signed(txn.out.compare_b),
                             txn.out.compare_a < txn.out.compare_b} iff (txn.br_en) {
            bins eq = {3'b100}; bins gt_both = {3'b000}; bins lt_both = {3'b011};
            bins lt_s_only = {3'b010}; bins lt_u_only = {3'b001};
        }
        x_f3_taken : cross cp_f3, cp_taken;
        x_f3_rel   : cross cp_f3, cp_rel;
    endgroup

    // CG-02: nguồn forward của hai toán hạng so sánh
    covergroup cg_fwd with function sample(br_jump_txn txn);
        option.per_instance = 1;
        cp_a : coverpoint txn.for_id_a { bins id = {RS1_DATA_ID}; bins ex = {RD_DATA_EX}; bins mem = {RD_DATA_MEM}; bins wb = {RD_DATA_WB}; }
        cp_b : coverpoint txn.for_id_b { bins id = {RS2_DATA_ID}; bins ex = {RD_DATA_EX}; bins mem = {RD_DATA_MEM}; bins wb = {RD_DATA_WB}; }
        x_ab : cross cp_a, cp_b;
    endgroup

    // CG-03: địa chỉ nhảy
    covergroup cg_target with function sample(br_jump_txn txn);
        option.per_instance = 1;
        cp_src : coverpoint txn.for_id_a iff (txn.jalr) {
            bins id = {RS1_DATA_ID}; bins ex = {RD_DATA_EX}; bins mem = {RD_DATA_MEM}; bins wb = {RD_DATA_WB};
        }
        cp_jalr : coverpoint txn.jalr { bins pc_rel = {0}; bins jalr = {1}; }
        cp_imm_sign : coverpoint txn.imm[31] { bins pos = {0}; bins neg = {1}; }
        // Tổng lẻ thì mới thấy được việc xóa bit 0
        cp_odd : coverpoint (txn.out.addr_a[0] ^ txn.out.addr_b[0]) iff (txn.jalr) { bins even = {0}; bins odd = {1}; }
        x_jalr_sign : cross cp_jalr, cp_imm_sign;
        x_src_odd   : cross cp_src, cp_odd;
    endgroup

    function new(mailbox #(br_jump_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_branch = new();
        cg_fwd = new();
        cg_target = new();
    endfunction

    function void sample_all(br_jump_txn txn);
        cg_branch.sample(txn);
        cg_fwd.sample(txn);
        cg_target.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        br_jump_txn txn;
        forever begin
            mon2cov.get(txn);
            sample_all(txn);
        end
    endtask

    function void report();
        real   c[3];
        string names[3];
        real   total;

        names[0] = "cg_branch"; c[0] = cg_branch.get_inst_coverage();
        names[1] = "cg_fwd"; c[1] = cg_fwd.get_inst_coverage();
        names[2] = "cg_target"; c[2] = cg_target.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          BR_JUMP FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 3; i++) begin
            $display("  BR_JUMP-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 3.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
