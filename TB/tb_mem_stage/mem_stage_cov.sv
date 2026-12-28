class mem_stage_cov;

    mailbox #(mem_stage_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-01: load / store theo thiết bị
    covergroup cg_access with function sample(mem_stage_txn txn);
        option.per_instance = 1;
        cp_op : coverpoint {txn.reg_mem.mem_ctrl.dmem_re, txn.reg_mem.mem_ctrl.dmem_wri} { bins none = {0}; bins store = {1}; bins load = {2}; }
        cp_acc : coverpoint txn.reg_mem.mem_ctrl.dmem_re
            iff (txn.reg_mem.mem_ctrl.dmem_re || txn.reg_mem.mem_ctrl.dmem_wri) { bins store = {0}; bins load = {1}; }
        cp_dev : coverpoint txn.out.dev_sel {
            bins sram = {DEV_SRAM}; bins uart = {DEV_UART}; bins gpio = {DEV_GPIO}; bins none = {DEV_NONE};
        }
        x_acc_dev : cross cp_acc, cp_dev;
    endgroup

    // CG-02: kích thước và vị trí byte
    covergroup cg_size with function sample(mem_stage_txn txn);
        option.per_instance = 1;
        cp_f3_off : coverpoint {txn.reg_mem.f3, txn.reg_mem.alu[1:0]} iff (txn.reg_mem.mem_ctrl.dmem_re) {
            bins lb0 = {5'b000_00}; bins lb1 = {5'b000_01}; bins lb2 = {5'b000_10}; bins lb3 = {5'b000_11};
            bins lh0 = {5'b001_00}; bins lh2 = {5'b001_10};
            bins lw  = {5'b010_00};
            bins lbu0 = {5'b100_00}; bins lbu1 = {5'b100_01}; bins lbu2 = {5'b100_10}; bins lbu3 = {5'b100_11};
            bins lhu0 = {5'b101_00}; bins lhu2 = {5'b101_10};
        }
        cp_st : coverpoint {txn.reg_mem.f3, txn.reg_mem.alu[1:0]} iff (txn.reg_mem.mem_ctrl.dmem_wri) {
            bins sb0 = {5'b000_00}; bins sb1 = {5'b000_01}; bins sb2 = {5'b000_10}; bins sb3 = {5'b000_11};
            bins sh0 = {5'b001_00}; bins sh2 = {5'b001_10};
            bins sw  = {5'b010_00};
        }
    endgroup

    // CG-03: thông tin chuyển sang WB
    covergroup cg_wb with function sample(mem_stage_txn txn);
        option.per_instance = 1;
        cp_sel : coverpoint txn.out.mem_reg.wb_ctrl.sel_wb { bins pc4 = {PC4_MEM}; bins alu = {ALU_MEM}; bins mem = {MEM_RDATA}; }
        cp_en  : coverpoint txn.out.mem_reg.wb_ctrl.reg_en { bins no = {0}; bins yes = {1}; }
        cp_neg : coverpoint txn.out.mem_reg.mem_rdata[31] iff (txn.reg_mem.mem_ctrl.dmem_re) { bins pos = {0}; bins neg = {1}; }
    endgroup

    function new(mailbox #(mem_stage_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_access = new();
        cg_size = new();
        cg_wb = new();
    endfunction

    function void sample_all(mem_stage_txn txn);
        cg_access.sample(txn);
        cg_size.sample(txn);
        cg_wb.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        mem_stage_txn txn;
        forever begin
            mon2cov.get(txn);
            sample_all(txn);
        end
    endtask

    function void report();
        real   c[3];
        string names[3];
        real   total;

        names[0] = "cg_access"; c[0] = cg_access.get_inst_coverage();
        names[1] = "cg_size"; c[1] = cg_size.get_inst_coverage();
        names[2] = "cg_wb"; c[2] = cg_wb.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          MEM_STAGE FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 3; i++) begin
            $display("  MEM_STAGE-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 3.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
