class decode_cov;

    mailbox #(decode_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-01: opcode
    covergroup cg_opcode with function sample(decode_txn txn);
        option.per_instance = 1;
        cp_opcode : coverpoint txn.ins[6:0] {
            bins load_ = {OPCODE_LOAD};
            bins store_ = {OPCODE_STORE};
            bins branch_ = {OPCODE_BRANCH};
            bins jal_ = {OPCODE_JAL};
            bins jalr_ = {OPCODE_JALR};
            bins op_imm_ = {OPCODE_OP_IMM};
            bins op_ = {OPCODE_OP};
            bins lui_ = {OPCODE_LUI};
            bins auipc_ = {OPCODE_AUIPC};
        }
        cp_valid : coverpoint (txn.ins[6:0] inside {OPCODE_LOAD, OPCODE_STORE, OPCODE_BRANCH, OPCODE_JAL,
                               OPCODE_JALR, OPCODE_OP_IMM, OPCODE_OP, OPCODE_LUI, OPCODE_AUIPC}) {
            bins valid = {1}; bins invalid = {0};
        }
    endgroup

    // CG-02: rs1_used theo opcode
    covergroup cg_rs1_used with function sample(decode_txn txn);
        option.per_instance = 1;
        cp_pair : coverpoint {txn.ins[6:0], txn.out.rs1_used} {
            bins load_1 = {{OPCODE_LOAD, 1'b1}};
            bins store_1 = {{OPCODE_STORE, 1'b1}};
            bins branch_1 = {{OPCODE_BRANCH, 1'b1}};
            bins jal_0 = {{OPCODE_JAL, 1'b0}};
            bins jalr_1 = {{OPCODE_JALR, 1'b1}};
            bins op_imm_1 = {{OPCODE_OP_IMM, 1'b1}};
            bins op_1 = {{OPCODE_OP, 1'b1}};
            bins lui_0 = {{OPCODE_LUI, 1'b0}};
            bins auipc_0 = {{OPCODE_AUIPC, 1'b0}};
        }
    endgroup

    // CG-03: rs2_used theo opcode
    covergroup cg_rs2_used with function sample(decode_txn txn);
        option.per_instance = 1;
        cp_pair : coverpoint {txn.ins[6:0], txn.out.rs2_used} {
            bins load_0 = {{OPCODE_LOAD, 1'b0}};
            bins store_1 = {{OPCODE_STORE, 1'b1}};
            bins branch_1 = {{OPCODE_BRANCH, 1'b1}};
            bins jal_0 = {{OPCODE_JAL, 1'b0}};
            bins jalr_0 = {{OPCODE_JALR, 1'b0}};
            bins op_imm_0 = {{OPCODE_OP_IMM, 1'b0}};
            bins op_1 = {{OPCODE_OP, 1'b1}};
            bins lui_0 = {{OPCODE_LUI, 1'b0}};
            bins auipc_0 = {{OPCODE_AUIPC, 1'b0}};
        }
    endgroup

    // CG-04: jump_en theo opcode
    covergroup cg_jump_en with function sample(decode_txn txn);
        option.per_instance = 1;
        cp_pair : coverpoint {txn.ins[6:0], txn.out.jump_en} {
            bins load_0 = {{OPCODE_LOAD, 1'b0}};
            bins store_0 = {{OPCODE_STORE, 1'b0}};
            bins branch_0 = {{OPCODE_BRANCH, 1'b0}};
            bins jal_1 = {{OPCODE_JAL, 1'b1}};
            bins jalr_1 = {{OPCODE_JALR, 1'b1}};
            bins op_imm_0 = {{OPCODE_OP_IMM, 1'b0}};
            bins op_0 = {{OPCODE_OP, 1'b0}};
            bins lui_0 = {{OPCODE_LUI, 1'b0}};
            bins auipc_0 = {{OPCODE_AUIPC, 1'b0}};
        }
    endgroup

    // CG-05: load theo funct3, extension = 1 với LB/LH/LW, = 0 với LBU/LHU
    covergroup cg_load_ext with function sample(decode_txn txn);
        option.per_instance = 1;
        cp_load : coverpoint {txn.ins[14:12], txn.out.deco.extension} iff (txn.ins[6:0] == OPCODE_LOAD) {
            bins lb = {4'b0001}; bins lh = {4'b0011}; bins lw = {4'b0101};
            bins lbu = {4'b1000}; bins lhu = {4'b1010};
        }
    endgroup

    function new(mailbox #(decode_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_opcode = new();
        cg_rs1_used = new();
        cg_rs2_used = new();
        cg_jump_en = new();
        cg_load_ext = new();
    endfunction

    function void sample_all(decode_txn txn);
        cg_opcode.sample(txn);
        cg_rs1_used.sample(txn);
        cg_rs2_used.sample(txn);
        cg_jump_en.sample(txn);
        cg_load_ext.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        decode_txn txn;
        forever begin
            mon2cov.get(txn);
            sample_all(txn);
        end
    endtask

    function void report();
        real   c[5];
        string names[5];
        real   total;

        names[0] = "cg_opcode"; c[0] = cg_opcode.get_inst_coverage();
        names[1] = "cg_rs1_used"; c[1] = cg_rs1_used.get_inst_coverage();
        names[2] = "cg_rs2_used"; c[2] = cg_rs2_used.get_inst_coverage();
        names[3] = "cg_jump_en"; c[3] = cg_jump_en.get_inst_coverage();
        names[4] = "cg_load_ext"; c[4] = cg_load_ext.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          DECODE FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 5; i++) begin
            $display("  DECODE-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 5.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
