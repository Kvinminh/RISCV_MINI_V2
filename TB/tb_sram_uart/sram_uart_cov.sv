class sram_uart_cov;

    mailbox #(sram_uart_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // CG-01: thao tác theo thiết bị, và mask khi ghi SRAM
    covergroup cg_access with function sample(sram_uart_txn txn);
        option.per_instance = 1;
        cp_wri : coverpoint txn.mem_wri { bins rd = {0}; bins wr = {1}; }
        cp_dev : coverpoint txn.dev_sel { bins sram = {DEV_SRAM}; bins uart = {DEV_UART}; bins gpio = {DEV_GPIO}; bins none = {DEV_NONE}; }
        cp_mask : coverpoint txn.mask iff (txn.mem_wri && txn.dev_sel == DEV_SRAM) {
            bins b0 = {4'b0001}; bins b1 = {4'b0010}; bins b2 = {4'b0100}; bins b3 = {4'b1000};
            bins h0 = {4'b0011}; bins h1 = {4'b1100}; bins w = {4'b1111};
        }
        x_wri_dev : cross cp_wri, cp_dev;
    endgroup

    // CG-02: 16 word đều được ghi và đọc
    covergroup cg_word with function sample(sram_uart_txn txn);
        option.per_instance = 1;
        cp_word : coverpoint txn.addr[11:2] iff (txn.dev_sel == DEV_SRAM) { bins lo[] = {[0:13]}; bins hi[] = {[1022:1023]}; }
        cp_wri  : coverpoint txn.mem_wri { bins rd = {0}; bins wr = {1}; }
        x_word_wri : cross cp_word, cp_wri;
    endgroup

    // CG-03: ghi rồi đọc ngay chu kỳ sau
    covergroup cg_seq with function sample(sram_uart_txn txn);
        option.per_instance = 1;
        cp_seq : coverpoint txn.mem_wri iff (txn.dev_sel == DEV_SRAM) {
            bins wr_rd = (1 => 0); bins rd_wr = (0 => 1); bins wr_wr = (1 => 1); bins rd_rd = (0 => 0);
        }
    endgroup

    function new(mailbox #(sram_uart_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_access = new();
        cg_word = new();
        cg_seq = new();
    endfunction

    function void sample_all(sram_uart_txn txn);
        cg_access.sample(txn);
        cg_word.sample(txn);
        cg_seq.sample(txn);
        sample_cnt++;
    endfunction

    // Nhận txn từ monitor
    task run();
        sram_uart_txn txn;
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
        names[1] = "cg_word"; c[1] = cg_word.get_inst_coverage();
        names[2] = "cg_seq"; c[2] = cg_seq.get_inst_coverage();

        total = 0;
        $display("==================================================");
        $display("          SRAM_UART FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        for (int i = 0; i < 3; i++) begin
            $display("  SRAM_UART-%02d %-20s : %6.2f%%", i + 1, names[i], c[i]);
            total += c[i];
        end
        total = total / 3.0;
        $display("--------------------------------------------------");
        $display("  TOTAL (average) : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT          : %s", (total >= goal) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction
endclass
