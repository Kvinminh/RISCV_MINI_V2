class lsu_store_test;

    lsu_store_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual lsu_store_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    localparam logic [31:0] WVAL = 32'h1122_3344;

    // Store: ghi rõ mask, dữ liệu đã dịch, và thiết bị nhận
    function void direct_store(string name, f3_e f3, logic [31:0] addr, logic [31:0] data,
                               dev_sel_e e_dev, logic [3:0] e_mask, logic [31:0] e_wdata);
        lsu_store_txn t = new();
        t.name       = name;
        t.f3         = f3;
        t.addr       = addr;
        t.rs2_data   = data;
        t.mem_re     = 0;
        t.mem_wri    = 1;
        t.has_direct = 1;
        t.direct.mask          = e_mask;
        t.direct.dev_sel       = e_dev;
        t.direct.sram_wdata    = e_wdata;
        t.direct.sram_mask     = (e_dev == DEV_SRAM) ? e_mask : 4'b0000;
        t.direct.sram_we       = (e_dev == DEV_SRAM);
        t.direct.uart_tx_data  = data[7:0];
        t.direct.uart_tx_valid = (e_dev == DEV_UART);
        env.agents.generator.add_direct(t);
    endfunction

    // Không phải store: không được ghi thiết bị nào
    function void direct_no_write(string name, bit re, dev_sel_e e_dev);
        lsu_store_txn t = new();
        t.name = name; t.f3 = F3_010; t.addr = 32'h0000_0100; t.rs2_data = WVAL;
        t.mem_re = re; t.mem_wri = 0;
        t.has_direct = 1;
        t.direct = '0; t.direct_mask = '0;
        t.direct.dev_sel            = e_dev;
        t.direct_mask.dev_sel       = dev_sel_e'(8'hFF);
        t.direct_mask.sram_we       = 1'b1;
        t.direct_mask.uart_tx_valid = 1'b1;
        env.agents.generator.add_direct(t);
    endfunction

    function void direct_f02();
        direct_store("VF-F02-01_SW",        F3_010, 32'h0000_0100, WVAL, DEV_SRAM, 4'b1111, 32'h1122_3344);
        direct_store("VF-F02-02_SB0",       F3_000, 32'h0000_0100, WVAL, DEV_SRAM, 4'b0001, 32'h1122_3344);
        direct_store("VF-F02-02_SB1",       F3_000, 32'h0000_0101, WVAL, DEV_SRAM, 4'b0010, 32'h2233_4400);
        direct_store("VF-F02-02_SB2",       F3_000, 32'h0000_0102, WVAL, DEV_SRAM, 4'b0100, 32'h3344_0000);
        direct_store("VF-F02-02_SB3",       F3_000, 32'h0000_0103, WVAL, DEV_SRAM, 4'b1000, 32'h4400_0000);
        direct_store("VF-F02-03_SH0",       F3_001, 32'h0000_0100, WVAL, DEV_SRAM, 4'b0011, 32'h1122_3344);
        direct_store("VF-F02-03_SH2",       F3_001, 32'h0000_0102, WVAL, DEV_SRAM, 4'b1100, 32'h3344_0000);
        direct_store("VF-F02-04_SB_UART",   F3_000, 32'h4000_0000, WVAL, DEV_UART, 4'b0001, 32'h1122_3344);
        direct_store("VF-F02-04_SW_UART",   F3_010, 32'h4000_0000, WVAL, DEV_UART, 4'b1111, 32'h1122_3344);
        direct_store("VF-F02-05_SW_UNMAP",  F3_010, 32'h1000_0000, WVAL, DEV_NONE, 4'b1111, 32'h1122_3344);
        direct_store("VF-F02-05_SW_GPIO",   F3_010, 32'h4000_1000, WVAL, DEV_GPIO, 4'b1111, 32'h1122_3344);
        direct_store("VF-F02-06_SW_0",      F3_010, 32'h0000_0100, 32'h0, DEV_SRAM, 4'b1111, 32'h0);
        direct_store("VF-F02-06_SW_FF",     F3_010, 32'h0000_0100, 32'hFFFF_FFFF, DEV_SRAM, 4'b1111, 32'hFFFF_FFFF);
        direct_store("VF-F02-06_SB3_FF",    F3_000, 32'h0000_0103, 32'h0000_00FF, DEV_SRAM, 4'b1000, 32'hFF00_0000);
        direct_store("VF-F02-07_SW_LAST",   F3_010, 32'h0000_0FFC, WVAL, DEV_SRAM, 4'b1111, 32'h1122_3344);
        direct_store("VF-F02-08_UART_LAST", F3_010, 32'h4000_0FFC, WVAL, DEV_UART, 4'b1111, 32'h1122_3344);
        direct_store("VF-F02-11_F3_BAD",    F3_011, 32'h1000_0000, WVAL, DEV_NONE, 4'b0000, 32'h1122_3344);
        direct_no_write("VF-F02-12_LOAD",   1, DEV_SRAM);
        direct_no_write("VF-F02-13_IDLE",   0, DEV_NONE);
    endfunction

    function void build_direct_tests();
        direct_f02();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     LSU_STORE FINAL REPORT");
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
