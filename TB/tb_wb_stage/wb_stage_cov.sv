class wb_stage_cov;

    mailbox #(wb_stage_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-01: nguồn dữ liệu ghi và cho phép ghi
    covergroup cg_sel with function sample(wb_stage_txn txn);
        option.per_instance = 1;
        cp_sel : coverpoint txn.reg_wb.wb_ctrl.sel_wb { bins pc4 = {PC4_MEM}; bins alu = {ALU_MEM}; bins mem = {MEM_RDATA}; }
        cp_en  : coverpoint txn.reg_wb.wb_ctrl.reg_en { bins no = {0}; bins yes = {1}; }
        x_sel_en : cross cp_sel, cp_en;
    endgroup

    // CG-02: thanh ghi đích và dữ liệu
    covergroup cg_rd with function sample(wb_stage_txn txn);
        option.per_instance = 1;
        cp_rd : coverpoint txn.out.wb.rd_addr { bins x[] = {[0:31]}; }
        cp_data : coverpoint txn.out.wb.rd_data {
            bins zero = {32'h0}; bins one = {32'h1}; bins ones = {32'hFFFF_FFFF};
            bins max_pos = {32'h7FFF_FFFF}; bins min_neg = {32'h8000_0000};
            bins pos = {[32'h2:32'h7FFF_FFFE]}; bins neg = {[32'h8000_0001:32'hFFFF_FFFE]};
        }
    endgroup

    function new(mailbox #(wb_stage_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_sel = new();
        cg_rd = new();
    endfunction

    function void sample_all(wb_stage_txn txn);
        cg_sel.sample(txn);
        cg_rd.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        wb_stage_txn txn;
        forever begin
            mon2cov.get(txn);
            sample_all(txn);
        end
    endtask

    function void report();
        real   c[2];
        string names[2];
        real   total;

        names[0] = "cg_sel"; c[0] = cg_sel.get_inst_coverage();
        names[1] = "cg_rd"; c[1] = cg_rd.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          WB_STAGE FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 2; i++) begin
            $display("  WB_STAGE-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 2.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
