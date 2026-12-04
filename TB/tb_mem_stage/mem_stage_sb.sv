class mem_stage_sb;

    mem_stage_ref ref_m;
    mailbox #(mem_stage_txn) mon2sb;
    int num_txn;

    int pass;
    int fail;
    int txn_err;
    event done;

    function new(mem_stage_ref ref_m,
                 mailbox #(mem_stage_txn) mon2sb,
                 int num_txn);
        this.mon2sb  = mon2sb;
        this.num_txn = num_txn;
        this.ref_m   = new();
        this.pass    = 0;
        this.fail    = 0;
        this.txn_err = 0;
    endfunction

    function void cmp(string stage, string fld,
                      longint unsigned act, longint unsigned exp_v);
        if (act !== exp_v) begin
            txn_err++;
            $error("[SB][FAIL][%s] %-12s ACTUAL=%0h  EXPECTED=%0h",
                   stage, fld, act, exp_v);
        end
    endfunction

    // 1. Address decoder: dev_sel
    function void chk_decode(mem_stage_txn t);
        cmp("DECODE", "dev_sel", 64'(t.dev_sel), 64'(t.expected_dev_sel));
    endfunction

    // 2. LSU ctrl: mask
    function void chk_lsu(mem_stage_txn t);
        cmp("LSU", "mask", 64'(t.mask), 64'(t.expected_mask));
    endfunction

    // 3. Store path
    // Input để debug: dev_sel, rs2_data, alu[1:0], dmem_wri
    function void chk_store(mem_stage_txn t);
        cmp("STORE", "sram_wdata",     64'(t.sram_wdata),     64'(t.expected_sram_wdata));
        cmp("STORE", "sram_mask",      64'(t.sram_mask),      64'(t.expected_sram_mask));
        cmp("STORE", "sram_we",        64'(t.sram_we),        64'(t.expected_sram_we));
        cmp("STORE", "uart_tx_data",   64'(t.uart_tx_data),   64'(t.expected_uart_tx_data));
        cmp("STORE", "uart_tx_valid",  64'(t.uart_tx_valid),  64'(t.expected_uart_tx_valid));
    endfunction

    // 4. Load path
    // Input để debug: dev_sel, sram_rdata, uart_rdata, mask, extension
    function void chk_load(mem_stage_txn t);
        cmp("LOAD", "mem_rdata_raw", 64'(t.mem_rdata_raw), 64'(t.expected_mem_rdata_raw));
        cmp("LOAD", "mem_rdata",     64'(t.mem_rdata),     64'(t.expected_mem_rdata));
    endfunction

    // 5. Output MEM/WB
    function void chk_output(mem_stage_txn t);
        if (t.mem_reg !== t.expected_mem_reg) begin
            txn_err++;
            $error("[SB][FAIL][OUT] mem_reg ACTUAL=%p EXPECTED=%p",
                   t.mem_reg, t.expected_mem_reg);
        end
    endfunction

    // 6. Forward info
    function void chk_fwd(mem_stage_txn t);
        if (t.for_mem_reg !== t.expected_for_mem_reg) begin
            txn_err++;
            $error("[SB][FAIL][FWD] for_mem_reg ACTUAL=%p EXPECTED=%p",
                   t.for_mem_reg, t.expected_for_mem_reg);
        end
    endfunction

    task dump_txn(mem_stage_txn t);
        $display("  ---- INPUT ----");
        $display("  alu=%0h f3=%0b extension=%0b", t.reg_mem.alu, t.reg_mem.f3, t.reg_mem.extension);
        $display("  dmem_re=%0b dmem_wri=%0b rs2_data=%0h",
                 t.reg_mem.mem_ctrl.dmem_re, t.reg_mem.mem_ctrl.dmem_wri, t.reg_mem.rs2_data);
        $display("  sram_rdata=%0h uart_rdata=%0h", t.sram_rdata, t.uart_rdata);
        $display("  rd_addr=%0d reg_en=%0b", t.reg_mem.rd_addr, t.reg_mem.wb_ctrl.reg_en);

        $display("  ---- DEV_SEL DUT / EXP ----");
        $display("  dev_sel = %0d / %0d", t.dev_sel, t.expected_dev_sel);

        $display("  ---- MASK DUT / EXP ----");
        $display("  mask = %0b / %0b", t.mask, t.expected_mask);

        $display("  ---- STORE DUT / EXP ----");
        $display("  sram_wdata = %0h / %0h", t.sram_wdata, t.expected_sram_wdata);
        $display("  sram_mask  = %0b / %0b", t.sram_mask, t.expected_sram_mask);
        $display("  sram_we    = %0b / %0b", t.sram_we, t.expected_sram_we);
        $display("  uart_data  = %0h / %0h", t.uart_tx_data, t.expected_uart_tx_data);
        $display("  uart_valid = %0b / %0b", t.uart_tx_valid, t.expected_uart_tx_valid);

        $display("  ---- LOAD DUT / EXP ----");
        $display("  rdata_raw = %0h / %0h", t.mem_rdata_raw, t.expected_mem_rdata_raw);
        $display("  rdata     = %0h / %0h", t.mem_rdata, t.expected_mem_rdata);
    endtask

    task run();
        mem_stage_txn txn;

        repeat (num_txn) begin
            mon2sb.get(txn);
            txn_err = 0;

            // Ref tính toàn bộ expected_*
            ref_m.predict(txn);

            chk_decode(txn);
            chk_lsu(txn);
            chk_store(txn);
            chk_load(txn);
            chk_output(txn);
            chk_fwd(txn);

            if (txn_err == 0) begin
                pass++;
            end
            else begin
                fail++;
                $display("[SB] MEM Transaction #%0d FAIL (%0d lỗi), dump:",
                         pass + fail, txn_err);
            end
        end

        -> done;
    endtask

    function void report();
        $display(
            "\n[SB] MEM_STAGE PASS=%0d FAIL=%0d RESULT=%s",
            pass, fail, (fail == 0) ? "PASS" : "FAIL"
        );
    endfunction

endclass