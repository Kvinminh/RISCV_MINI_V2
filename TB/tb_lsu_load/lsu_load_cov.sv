class lsu_load_cov;

    mailbox #(lsu_load_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-01: loại load, vị trí byte, thiết bị
    covergroup cg_load with function sample(lsu_load_txn txn);
        option.per_instance = 1;
        cp_f3_off : coverpoint {txn.f3, txn.addr[1:0]} iff (txn.mem_re) {
            bins lb0 = {5'b000_00}; bins lb1 = {5'b000_01}; bins lb2 = {5'b000_10}; bins lb3 = {5'b000_11};
            bins lh0 = {5'b001_00}; bins lh2 = {5'b001_10};
            bins lw  = {5'b010_00};
            bins lbu0 = {5'b100_00}; bins lbu1 = {5'b100_01}; bins lbu2 = {5'b100_10}; bins lbu3 = {5'b100_11};
            bins lhu0 = {5'b101_00}; bins lhu2 = {5'b101_10};
        }
        cp_dev : coverpoint txn.out.dev_sel iff (txn.mem_re) {
            bins sram = {DEV_SRAM}; bins uart = {DEV_UART}; bins gpio = {DEV_GPIO}; bins none = {DEV_NONE};
        }
        cp_op : coverpoint {txn.mem_re, txn.mem_wri} { bins none = {0}; bins store = {1}; bins load = {2}; }
    endgroup

    // CG-02: mở rộng dấu, bit dấu của byte/half được đọc
    covergroup cg_sign with function sample(lsu_load_txn txn);
        option.per_instance = 1;
        cp_f3 : coverpoint txn.f3 iff (txn.mem_re && txn.out.dev_sel inside {DEV_SRAM, DEV_UART}) {
            bins lb = {F3_000}; bins lh = {F3_001}; bins lbu = {F3_100}; bins lhu = {F3_101};
        }
        cp_sign : coverpoint (txn.f3[0] ? (txn.addr[1] ? txn.out.rdata_raw[31] : txn.out.rdata_raw[15])
                                        : txn.out.rdata_raw[{txn.addr[1:0], 3'b111}]) {
            bins pos = {0}; bins neg = {1};
        }
        x_f3_sign : cross cp_f3, cp_sign;
    endgroup

    // CG-03: dữ liệu đọc từ SRAM
    covergroup cg_data with function sample(lsu_load_txn txn);
        option.per_instance = 1;
        cp_raw : coverpoint txn.sram_rdata iff (txn.mem_re && txn.out.dev_sel == DEV_SRAM) {
            bins zero = {32'h0}; bins one = {32'h1}; bins ones = {32'hFFFF_FFFF};
            bins max_pos = {32'h7FFF_FFFF}; bins min_neg = {32'h8000_0000};
            bins pos = {[32'h2:32'h7FFF_FFFE]}; bins neg = {[32'h8000_0001:32'hFFFF_FFFE]};
        }
    endgroup

    function new(mailbox #(lsu_load_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_load = new();
        cg_sign = new();
        cg_data = new();
    endfunction

    function void sample_all(lsu_load_txn txn);
        cg_load.sample(txn);
        cg_sign.sample(txn);
        cg_data.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        lsu_load_txn txn;
        forever begin
            mon2cov.get(txn);
            sample_all(txn);
        end
    endtask

    function void report();
        real   c[3];
        string names[3];
        real   total;

        names[0] = "cg_load"; c[0] = cg_load.get_inst_coverage();
        names[1] = "cg_sign"; c[1] = cg_sign.get_inst_coverage();
        names[2] = "cg_data"; c[2] = cg_data.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          LSU_LOAD FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 3; i++) begin
            $display("  LSU_LOAD-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 3.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
