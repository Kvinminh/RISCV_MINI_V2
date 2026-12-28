class immgen_cov;

    mailbox #(immgen_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-01: đủ 5 format và đủ opcode
    covergroup cg_fmt with function sample(immgen_txn txn);
        option.per_instance = 1;
        cp_sel : coverpoint txn.imm_sel {
            bins i_type = {IMMGEN_I}; bins s_type = {IMMGEN_S}; bins b_type = {IMMGEN_B};
            bins u_type = {IMMGEN_U}; bins j_type = {IMMGEN_J};
        }
        cp_opcode : coverpoint txn.ins[6:0] {
            bins op_imm = {OPCODE_OP_IMM}; bins load = {OPCODE_LOAD}; bins jalr = {OPCODE_JALR};
            bins store = {OPCODE_STORE}; bins branch = {OPCODE_BRANCH}; bins jal = {OPCODE_JAL};
            bins lui = {OPCODE_LUI}; bins auipc = {OPCODE_AUIPC};
        }
    endgroup

    // CG-02: giá trị imm, mỗi format có đủ âm / dương / toàn 0 / toàn 1
    covergroup cg_val with function sample(immgen_txn txn);
        option.per_instance = 1;
        cp_sel : coverpoint txn.imm_sel {
            bins i_type = {IMMGEN_I}; bins s_type = {IMMGEN_S}; bins b_type = {IMMGEN_B};
            bins u_type = {IMMGEN_U}; bins j_type = {IMMGEN_J};
        }
        cp_sign : coverpoint txn.ins[31] { bins pos = {0}; bins neg = {1}; }
        cp_field : coverpoint txn.ins[31:7] {
            bins all0 = {25'h0}; bins all1 = {25'h1FF_FFFF};
            bins other = {[25'h1:25'h1FF_FFFE]};
        }
        cp_out : coverpoint txn.out.imm_out {
            bins zero      = {32'h0};
            bins minus     = {[32'hFFFF_FFFE:32'hFFFF_FFFF]};
            bins pos_small = {[32'd1:32'd255]};
            bins pos_large = {[32'd256:32'h7FFF_FFFF]};
            bins neg       = {[32'h8000_0000:32'hFFFF_FFFD]};
        }
        x_sel_sign  : cross cp_sel, cp_sign;
        x_sel_field : cross cp_sel, cp_field;
    endgroup

    function new(mailbox #(immgen_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_fmt = new();
        cg_val = new();
    endfunction

    function void sample_all(immgen_txn txn);
        cg_fmt.sample(txn);
        cg_val.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        immgen_txn txn;
        forever begin
            mon2cov.get(txn);
            sample_all(txn);
        end
    endtask

    function void report();
        real   c[2];
        string names[2];
        real   total;

        names[0] = "cg_fmt"; c[0] = cg_fmt.get_inst_coverage();
        names[1] = "cg_val"; c[1] = cg_val.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          IMMGEN FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 2; i++) begin
            $display("  IMMGEN-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 2.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
