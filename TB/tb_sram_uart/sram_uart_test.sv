class sram_uart_test;

    sram_uart_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual sram_uart_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    // e_rdata = dữ liệu nhìn thấy trong chu kỳ này. chk = 0 khi ô nhớ chưa từng được ghi
    function void direct_apply(string name, dev_sel_e dev, bit wri, logic [31:0] addr, logic [3:0] mask,
                               logic [31:0] data, logic [31:0] e_rdata, bit e_tx, bit chk = 1);
        sram_uart_txn t = new();
        t.name     = name;
        t.dev_sel  = dev;
        t.mem_wri  = wri;
        t.addr     = addr;
        t.mask     = mask;
        t.rs2_data = data;
        t.has_direct = 1;
        t.direct.rdata_raw     = e_rdata;
        t.direct.uart_tx_valid = e_tx;
        t.direct.uart_tx_data  = data[7:0];
        if (!chk) t.direct_mask.rdata_raw = '0;
        env.agents.generator.add_direct(t);
    endfunction

    // VF-F01: ghi / đọc SRAM
    function void direct_sram();
        direct_apply("VF-F01-01_SW",       DEV_SRAM, 1, 32'h100, 4'b1111, 32'h1122_3344, 32'h0, 0, 0);
        direct_apply("VF-F01-01_LW",       DEV_SRAM, 0, 32'h100, 4'b1111, 32'h0,         32'h1122_3344, 0);
        // Ghi từng byte, các byte khác phải giữ nguyên
        direct_apply("VF-F01-02_SB0",      DEV_SRAM, 1, 32'h100, 4'b0001, 32'h0000_00AA, 32'h1122_3344, 0);
        direct_apply("VF-F01-02_SB1",      DEV_SRAM, 1, 32'h101, 4'b0010, 32'h0000_00BB, 32'h1122_33AA, 0);
        direct_apply("VF-F01-02_SB2",      DEV_SRAM, 1, 32'h102, 4'b0100, 32'h0000_00CC, 32'h1122_BBAA, 0);
        direct_apply("VF-F01-02_SB3",      DEV_SRAM, 1, 32'h103, 4'b1000, 32'h0000_00DD, 32'h11CC_BBAA, 0);
        direct_apply("VF-F01-02_CHECK",    DEV_SRAM, 0, 32'h100, 4'b1111, 32'h0,         32'hDDCC_BBAA, 0);
        direct_apply("VF-F01-03_SH0",      DEV_SRAM, 1, 32'h100, 4'b0011, 32'h0000_1234, 32'hDDCC_BBAA, 0);
        direct_apply("VF-F01-03_SH2",      DEV_SRAM, 1, 32'h102, 4'b1100, 32'h0000_5678, 32'hDDCC_1234, 0);
        direct_apply("VF-F01-03_CHECK",    DEV_SRAM, 0, 32'h100, 4'b1111, 32'h0,         32'h5678_1234, 0);
        // mem_wri = 0 hoặc thiết bị khác thì SRAM không đổi
        direct_apply("VF-F01-04_NO_WRI",   DEV_SRAM, 0, 32'h100, 4'b1111, 32'hFFFF_FFFF, 32'h5678_1234, 0);
        direct_apply("VF-F01-05_NONE",     DEV_NONE, 1, 32'h100, 4'b1111, 32'hFFFF_FFFF, 32'h0, 0);
        direct_apply("VF-F01-05_GPIO",     DEV_GPIO, 1, 32'h100, 4'b1111, 32'hFFFF_FFFF, 32'h0, 0);
        direct_apply("VF-F01-05_CHECK",    DEV_SRAM, 0, 32'h100, 4'b1111, 32'h0,         32'h5678_1234, 0);
        // Word đầu và word cuối không đè lên nhau
        direct_apply("VF-F01-06_FIRST",    DEV_SRAM, 1, 32'h000, 4'b1111, 32'hAAAA_AAAA, 32'h0, 0, 0);
        direct_apply("VF-F01-06_LAST",     DEV_SRAM, 1, 32'hFFC, 4'b1111, 32'h5555_5555, 32'h0, 0, 0);
        direct_apply("VF-F01-06_RD_FIRST", DEV_SRAM, 0, 32'h000, 4'b1111, 32'h0,         32'hAAAA_AAAA, 0);
        direct_apply("VF-F01-06_RD_LAST",  DEV_SRAM, 0, 32'hFFC, 4'b1111, 32'h0,         32'h5555_5555, 0);
    endfunction

    // VF-F02: UART, log mô phỏng sẽ in ra "OK"
    function void direct_uart();
        direct_apply("VF-F02-01_TX_O",     DEV_UART, 1, 32'h4000_0000, 4'b0001, 32'h0000_004F, 32'h0, 1);
        direct_apply("VF-F02-02_TX_K",     DEV_UART, 1, 32'h4000_0000, 4'b0001, 32'hFFFF_FF4B, 32'h0, 1);
        direct_apply("VF-F02-03_TX_NL",    DEV_UART, 1, 32'h4000_0000, 4'b0001, 32'h0000_000A, 32'h0, 1);
        direct_apply("VF-F02-04_RX_0",     DEV_UART, 0, 32'h4000_0000, 4'b1111, 32'h0000_0041, 32'h0, 0);
        // UART có addr[11:2] = 0 nhưng không được ghi đè word 0 của SRAM
        direct_apply("VF-F02-05_SRAM_OK",  DEV_SRAM, 0, 32'h000, 4'b1111, 32'h0,         32'hAAAA_AAAA, 0);
    endfunction

    function void build_direct_tests();
        direct_sram();
        direct_uart();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     SRAM_UART FINAL REPORT");
        $display("============================================================");
        env.report();
        $display("[FINAL] FUNCTIONAL CHECKING = %s",
                 (env.scoreboard.fail == 0) ? "PASS" : "FAIL");
        $display("============================================================");
    endfunction

    //////////////////////////////////////////
    // RUN
    //////////////////////////////////////////
    task run();
        if (mode != "random") build_direct_tests();
        env.run();
        report();
    endtask

endclass
