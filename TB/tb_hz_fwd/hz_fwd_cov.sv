class hz_fwd_cov;

    mailbox #(hz_fwd_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-HZ: tình huống hazard và loại lệnh ở ID
    covergroup cg_hazard with function sample(hz_fwd_txn txn);
        option.per_instance = 1;
        cp_ctl : coverpoint {txn.jump_en, txn.br_en, txn.br_taken} {
            bins none = {3'b000, 3'b001}; bins jump = {3'b100, 3'b101};
            bins br_nt = {3'b010}; bins br_t = {3'b011};
        }
        // 0: không phụ thuộc, 1: rs1, 2: rs2, 3: cả hai
        cp_ex : coverpoint {txn.rs2_used && txn.for_info_ex.reg_en && txn.rs2_addr != 0 && txn.rs2_addr == txn.for_info_ex.rd_addr,
                            txn.rs1_used && txn.for_info_ex.reg_en && txn.rs1_addr != 0 && txn.rs1_addr == txn.for_info_ex.rd_addr} {
            bins none = {0}; bins rs1 = {1}; bins rs2 = {2}; bins both = {3};
        }
        cp_mem : coverpoint {txn.rs2_used && txn.for_info_mem.reg_en && txn.rs2_addr != 0 && txn.rs2_addr == txn.for_info_mem.rd_addr,
                             txn.rs1_used && txn.for_info_mem.reg_en && txn.rs1_addr != 0 && txn.rs1_addr == txn.for_info_mem.rd_addr} {
            bins none = {0}; bins rs1 = {1}; bins rs2 = {2}; bins both = {3};
        }
        cp_ex_load  : coverpoint txn.for_info_ex.mem_re  { bins alu = {0}; bins load = {1}; }
        cp_mem_load : coverpoint txn.for_info_mem.mem_re { bins alu = {0}; bins load = {1}; }
        cp_out : coverpoint {txn.out.hzd_ctrl.stall_pc, txn.out.hzd_ctrl.flush_if_id} {
            bins idle = {2'b00}; bins flush = {2'b01}; bins stall = {2'b10};
        }
        x_ex  : cross cp_ctl, cp_ex, cp_ex_load;
        x_mem : cross cp_ctl, cp_mem, cp_mem_load;
    endgroup

    // CG-FW: rs1 trùng rd của những stage nào (EX, MEM, WB)
    covergroup cg_fwd_a with function sample(hz_fwd_txn txn);
        option.per_instance = 1;
        cp_match : coverpoint {txn.for_info_ex.reg_en && txn.rs1_addr != 0 && txn.rs1_addr == txn.for_info_ex.rd_addr,
                               txn.for_info_mem.reg_en && txn.rs1_addr != 0 && txn.rs1_addr == txn.for_info_mem.rd_addr,
                               txn.for_info_wb.reg_en && txn.rs1_addr != 0 && txn.rs1_addr == txn.for_info_wb.rd_addr} {
            bins m[] = {[0:7]};               // 8 tổ hợp, kiểm tra được thứ tự ưu tiên
        }
        cp_id : coverpoint txn.out.for_id_a {
            bins id = {RS1_DATA_ID}; bins ex = {RD_DATA_EX}; bins mem = {RD_DATA_MEM}; bins wb = {RD_DATA_WB};
        }
        cp_ex : coverpoint txn.out.for_ex_a {
            bins ex = {RD_EX}; bins mem = {RD_MEM}; bins wb = {RD_WB};
        }
    endgroup

    // CG-FW: rs2 trùng rd của những stage nào (EX, MEM, WB)
    covergroup cg_fwd_b with function sample(hz_fwd_txn txn);
        option.per_instance = 1;
        cp_match : coverpoint {txn.for_info_ex.reg_en && txn.rs2_addr != 0 && txn.rs2_addr == txn.for_info_ex.rd_addr,
                               txn.for_info_mem.reg_en && txn.rs2_addr != 0 && txn.rs2_addr == txn.for_info_mem.rd_addr,
                               txn.for_info_wb.reg_en && txn.rs2_addr != 0 && txn.rs2_addr == txn.for_info_wb.rd_addr} {
            bins m[] = {[0:7]};               // 8 tổ hợp, kiểm tra được thứ tự ưu tiên
        }
        cp_id : coverpoint txn.out.for_id_b {
            bins id = {RS2_DATA_ID}; bins ex = {RD_DATA_EX}; bins mem = {RD_DATA_MEM}; bins wb = {RD_DATA_WB};
        }
        cp_ex : coverpoint txn.out.for_ex_b {
            bins ex = {RD_EX}; bins mem = {RD_MEM}; bins wb = {RD_WB};
        }
    endgroup

    function new(mailbox #(hz_fwd_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_hazard = new();
        cg_fwd_a = new();
        cg_fwd_b = new();
    endfunction

    function void sample_all(hz_fwd_txn txn);
        cg_hazard.sample(txn);
        cg_fwd_a.sample(txn);
        cg_fwd_b.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        hz_fwd_txn txn;
        forever begin
            mon2cov.get(txn);
            sample_all(txn);
        end
    endtask

    function void report();
        real   c[3];
        string names[3];
        real   total;

        names[0] = "cg_hazard"; c[0] = cg_hazard.get_inst_coverage();
        names[1] = "cg_fwd_a"; c[1] = cg_fwd_a.get_inst_coverage();
        names[2] = "cg_fwd_b"; c[2] = cg_fwd_b.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          HZ_FWD FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 3; i++) begin
            $display("  HZ_FWD-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 3.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
