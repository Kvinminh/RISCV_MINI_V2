class ex_stage_cov;

    mailbox #(ex_stage_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-01: phép ALU
    covergroup cg_op with function sample(ex_stage_txn txn);
        option.per_instance = 1;
        cp_r : coverpoint {txn.reg_ex.f7_5, txn.reg_ex.f3} iff (txn.reg_ex.ex_ctrl.alu_op == ALU_RTYPE) {
            bins add = {4'b0000}; bins sub = {4'b1000}; bins sll = {4'b0001}; bins slt = {4'b0010}; bins sltu = {4'b0011};
            bins xor_ = {4'b0100}; bins srl = {4'b0101}; bins sra = {4'b1101}; bins or_ = {4'b0110}; bins and_ = {4'b0111};
        }
        cp_i : coverpoint {txn.reg_ex.f7_5, txn.reg_ex.f3} iff (txn.reg_ex.ex_ctrl.alu_op == ALU_ITYPE) {
            bins addi = {4'b0000}; bins addi_neg = {4'b1000};   // imm[10]=1, vẫn phải là ADD
            bins slli = {4'b0001}; bins slti = {4'b0010, 4'b1010}; bins sltiu = {4'b0011, 4'b1011};
            bins xori = {4'b0100, 4'b1100}; bins srli = {4'b0101}; bins srai = {4'b1101};
            bins ori = {4'b0110, 4'b1110}; bins andi = {4'b0111, 4'b1111};
        }
        cp_op : coverpoint txn.reg_ex.ex_ctrl.alu_op { bins add_sub = {ALU_ADD_SUB}; bins rtype = {ALU_RTYPE}; bins itype = {ALU_ITYPE}; }
    endgroup

    // rs có được stage đó ghi không
    static function bit hit(logic [4:0] rs, for_info_t info);
        return info.reg_en && (rs != 0) && (info.rd_addr == rs);
    endfunction

    // CG-02: forward và chọn toán hạng
    covergroup cg_mux with function sample(ex_stage_txn txn);
        option.per_instance = 1;
        // {MEM trùng, WB trùng}
        cp_fa : coverpoint {hit(txn.reg_ex.rs1_addr, txn.for_info_mem), hit(txn.reg_ex.rs1_addr, txn.for_info_wb)} {
            bins none = {0}; bins wb = {1}; bins mem = {2}; bins both = {3};
        }
        cp_fb : coverpoint {hit(txn.reg_ex.rs2_addr, txn.for_info_mem), hit(txn.reg_ex.rs2_addr, txn.for_info_wb)} {
            bins none = {0}; bins wb = {1}; bins mem = {2}; bins both = {3};
        }
        cp_sa : coverpoint txn.reg_ex.ex_ctrl.sel_a { bins rs1 = {RS1_EX}; bins pc = {PC_CUR_EX}; bins zero = {ZERO_EX}; }
        cp_sb : coverpoint txn.reg_ex.ex_ctrl.sel_b { bins rs2 = {RS2_EX}; bins imm = {IMM_EX}; }
        x_a  : cross cp_fa, cp_sa;
        x_b  : cross cp_fb, cp_sb;
        // {rs1: MEM, WB, rs2: MEM, WB}. Nếu một rs trùng cả MEM lẫn WB thì hai rd bằng nhau,
        // nên rs kia không thể chỉ trùng một bên: 7, 11, 13, 14 không thể xảy ra.
        cp_ab : coverpoint {hit(txn.reg_ex.rs1_addr, txn.for_info_mem), hit(txn.reg_ex.rs1_addr, txn.for_info_wb),
                            hit(txn.reg_ex.rs2_addr, txn.for_info_mem), hit(txn.reg_ex.rs2_addr, txn.for_info_wb)} {
            bins ab[] = {[0:6], [8:10], 12, 15};
            illegal_bins khong_the = {7, 11, 13, 14};
        }
    endgroup

    // CG-03: giá trị toán hạng A, B thật sự vào ALU
    covergroup cg_val with function sample(ex_stage_txn txn);
        option.per_instance = 1;
        cp_A : coverpoint txn.out.A { bins zero = {32'h0}; bins one = {32'h1}; bins ones = {32'hFFFF_FFFF};
            bins max_pos = {32'h7FFF_FFFF}; bins min_neg = {32'h8000_0000};
            bins pos = {[32'h2:32'h7FFF_FFFE]}; bins neg = {[32'h8000_0001:32'hFFFF_FFFE]}; }
        cp_B : coverpoint txn.out.B { bins zero = {32'h0}; bins one = {32'h1}; bins ones = {32'hFFFF_FFFF};
            bins max_pos = {32'h7FFF_FFFF}; bins min_neg = {32'h8000_0000};
            bins pos = {[32'h2:32'h7FFF_FFFE]}; bins neg = {[32'h8000_0001:32'hFFFF_FFFE]}; }
    endgroup

    function new(mailbox #(ex_stage_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_op = new();
        cg_mux = new();
        cg_val = new();
    endfunction

    function void sample_all(ex_stage_txn txn);
        cg_op.sample(txn);
        cg_mux.sample(txn);
        cg_val.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        ex_stage_txn txn;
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
        names[1] = "cg_mux"; c[1] = cg_mux.get_inst_coverage();
        names[2] = "cg_val"; c[2] = cg_val.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          EX_STAGE FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 3; i++) begin
            $display("  EX_STAGE-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 3.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
