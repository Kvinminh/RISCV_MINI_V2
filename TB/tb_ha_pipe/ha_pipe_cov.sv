class ha_pipe_cov;

    mailbox #(ha_pipe_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-HZ: tình huống hazard và loại lệnh ở ID
    covergroup cg_hazard with function sample(ha_pipe_txn txn);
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

    // CG-02: chuỗi điều khiển qua các chu kỳ
    covergroup cg_seq with function sample(ha_pipe_txn txn);
        option.per_instance = 1;
        cp_rst  : coverpoint txn.rst_n { bins reset = {0}; bins run = {1}; }
        cp_act  : coverpoint {txn.out.hzd_ctrl.stall_pc, txn.out.hzd_ctrl.flush_if_id} iff (txn.rst_n) {
            bins stall_then_run   = (2'b10 => 2'b00);
            bins stall_then_flush = (2'b10 => 2'b01);
            bins flush_then_run   = (2'b01 => 2'b00);
            bins stall_twice      = (2'b10 => 2'b10);
        }
    endgroup

    function new(mailbox #(ha_pipe_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_hazard = new();
        cg_seq = new();
    endfunction

    function void sample_all(ha_pipe_txn txn);
        cg_hazard.sample(txn);
        cg_seq.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        ha_pipe_txn txn;
        forever begin
            mon2cov.get(txn);
            sample_all(txn);
        end
    endtask

    function void report();
        real   c[2];
        string names[2];
        real   total;

        names[0] = "cg_hazard"; c[0] = cg_hazard.get_inst_coverage();
        names[1] = "cg_seq"; c[1] = cg_seq.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          HA_PIPE FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 2; i++) begin
            $display("  HA_PIPE-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 2.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
