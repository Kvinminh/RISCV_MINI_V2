class lsu_store_cov;

    mailbox #(lsu_store_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-01: loại store và vị trí byte
    covergroup cg_store with function sample(lsu_store_txn txn);
        option.per_instance = 1;
        // {f3, offset}, chỉ gồm các tổ hợp căn địa chỉ đúng
        cp_f3_off : coverpoint {txn.f3, txn.addr[1:0]} iff (txn.mem_wri) {
            bins sb0 = {5'b000_00}; bins sb1 = {5'b000_01}; bins sb2 = {5'b000_10}; bins sb3 = {5'b000_11};
            bins sh0 = {5'b001_00}; bins sh2 = {5'b001_10};
            bins sw  = {5'b010_00};
        }
        cp_dev : coverpoint txn.out.dev_sel iff (txn.mem_wri) {
            bins sram = {DEV_SRAM}; bins uart = {DEV_UART}; bins gpio = {DEV_GPIO}; bins none = {DEV_NONE};
        }
        cp_op : coverpoint {txn.mem_re, txn.mem_wri} { bins none = {0}; bins store = {1}; bins load = {2}; }
        x_f3_dev : cross cp_f3_off, cp_dev;
    endgroup

    // CG-02: dữ liệu ghi
    covergroup cg_data with function sample(lsu_store_txn txn);
        option.per_instance = 1;
        cp_data : coverpoint txn.rs2_data iff (txn.mem_wri) {
            bins zero = {32'h0}; bins one = {32'h1}; bins ones = {32'hFFFF_FFFF};
            bins max_pos = {32'h7FFF_FFFF}; bins min_neg = {32'h8000_0000};
            bins pos = {[32'h2:32'h7FFF_FFFE]}; bins neg = {[32'h8000_0001:32'hFFFF_FFFE]};
        }
    endgroup

    function new(mailbox #(lsu_store_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_store = new();
        cg_data = new();
    endfunction

    function void sample_all(lsu_store_txn txn);
        cg_store.sample(txn);
        cg_data.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        lsu_store_txn txn;
        forever begin
            mon2cov.get(txn);
            sample_all(txn);
        end
    endtask

    function void report();
        real   c[2];
        string names[2];
        real   total;

        names[0] = "cg_store"; c[0] = cg_store.get_inst_coverage();
        names[1] = "cg_data"; c[1] = cg_data.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          LSU_STORE FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 2; i++) begin
            $display("  LSU_STORE-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 2.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
