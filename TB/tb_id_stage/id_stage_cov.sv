class id_stage_cov;

    mailbox #(id_stage_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-01: loại lệnh
    covergroup cg_op with function sample(id_stage_txn txn);
        option.per_instance = 1;
        cp_op : coverpoint txn.reg_id.ins[6:0] {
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
        cp_ctl : coverpoint {txn.out.hzd_ctrl.stall_pc, txn.out.hzd_ctrl.flush_if_id} {
            bins idle = {0}; bins flush = {1}; bins stall = {2};
        }
        cp_rst : coverpoint txn.rst_n { bins reset = {0}; bins run = {1}; }
    endgroup

    // rs có được stage đó ghi không
    static function bit hit(logic [4:0] rs, for_info_t info);
        return info.reg_en && (rs != 0) && (info.rd_addr == rs);
    endfunction

    // CG-02: nguồn rs1 / rs2 của lệnh ở ID. {EX, MEM, WB} trùng rs, EX thắng MEM thắng WB
    covergroup cg_src with function sample(id_stage_txn txn);
        option.per_instance = 1;
        cp_a : coverpoint {hit(txn.reg_id.ins[19:15], txn.for_info_ex), hit(txn.reg_id.ins[19:15], txn.for_info_mem),
                           hit(txn.reg_id.ins[19:15], txn.for_info_wb)} {
            bins rf = {3'b000}; bins wb = {3'b001}; bins mem = {3'b010, 3'b011}; bins ex = {[3'b100:3'b111]};
        }
        cp_b : coverpoint {hit(txn.reg_id.ins[24:20], txn.for_info_ex), hit(txn.reg_id.ins[24:20], txn.for_info_mem),
                           hit(txn.reg_id.ins[24:20], txn.for_info_wb)} {
            bins rf = {3'b000}; bins wb = {3'b001}; bins mem = {3'b010, 3'b011}; bins ex = {[3'b100:3'b111]};
        }
        cp_kind : coverpoint txn.reg_id.ins[6:0] { bins branch = {OPCODE_BRANCH}; bins jalr = {OPCODE_JALR}; }
        x_a_kind : cross cp_a, cp_kind;
        x_ab     : cross cp_a, cp_b;
    endgroup

    // CG-03: kết quả branch theo f3
    covergroup cg_branch with function sample(id_stage_txn txn);
        option.per_instance = 1;
        cp_f3 : coverpoint txn.reg_id.ins[14:12] iff (txn.out.jump.br_en) {
            bins beq = {0}; bins bne = {1}; bins blt = {4}; bins bge = {5}; bins bltu = {6}; bins bgeu = {7};
        }
        cp_taken : coverpoint txn.out.jump.br_taken iff (txn.out.jump.br_en) { bins no = {0}; bins yes = {1}; }
        x_f3_taken : cross cp_f3, cp_taken;
    endgroup

    function new(mailbox #(id_stage_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_op = new();
        cg_src = new();
        cg_branch = new();
    endfunction

    function void sample_all(id_stage_txn txn);
        cg_op.sample(txn);
        cg_src.sample(txn);
        cg_branch.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        id_stage_txn txn;
        forever begin
            mon2cov.get(txn);
            sample_all(txn);
        end
    endtask

    function void report();
        real   c[3];
        string names[3];
        real   total;

        names[0] = "cg_op"; c[0] = cg_op.get_inst_coverage();
        names[1] = "cg_src"; c[1] = cg_src.get_inst_coverage();
        names[2] = "cg_branch"; c[2] = cg_branch.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          ID_STAGE FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 3; i++) begin
            $display("  ID_STAGE-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 3.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
