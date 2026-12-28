class lsu_load_test;

    lsu_load_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual lsu_load_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    localparam logic [31:0] RAW_MIX = 32'h807F_C35A;   // B3=80 B2=7F B1=C3 B0=5A
    localparam logic [31:0] RAW_EXT = 32'h7FFF_8000;   // H1=7FFF H0=8000
    localparam logic [31:0] JUNK    = 32'hDEAD_BEEF;   // nguồn KHÔNG được chọn

    function void direct_load(string name, f3_e f3, logic [31:0] addr, logic [31:0] sram, logic [31:0] uart,
                              dev_sel_e e_dev, logic [3:0] e_mask, logic [31:0] e_raw, logic [31:0] e_rdata, bit re = 1);
        lsu_load_txn t = new();
        t.name       = name;
        t.f3         = f3;
        t.addr       = addr;
        t.mem_re     = re;
        t.mem_wri    = 0;
        t.extension  = !f3[2];
        t.sram_rdata = sram;
        t.uart_rdata = uart;
        t.has_direct = 1;
        t.direct     = {e_mask, e_dev, e_raw, e_rdata};
        env.agents.generator.add_direct(t);
    endfunction

    function void direct_f01();
        direct_load("VF-F01-01_LW",       F3_010, 32'h100, RAW_MIX, JUNK, DEV_SRAM, 4'b1111, RAW_MIX, 32'h807F_C35A);
        direct_load("VF-F01-02_LB0",      F3_000, 32'h100, RAW_MIX, JUNK, DEV_SRAM, 4'b0001, RAW_MIX, 32'h0000_005A);
        direct_load("VF-F01-03_LB1",      F3_000, 32'h101, RAW_MIX, JUNK, DEV_SRAM, 4'b0010, RAW_MIX, 32'hFFFF_FFC3);
        direct_load("VF-F01-02_LB2",      F3_000, 32'h102, RAW_MIX, JUNK, DEV_SRAM, 4'b0100, RAW_MIX, 32'h0000_007F);
        direct_load("VF-F01-03_LB3",      F3_000, 32'h103, RAW_MIX, JUNK, DEV_SRAM, 4'b1000, RAW_MIX, 32'hFFFF_FF80);
        direct_load("VF-F01-04_LBU1",     F3_100, 32'h101, RAW_MIX, JUNK, DEV_SRAM, 4'b0010, RAW_MIX, 32'h0000_00C3);
        direct_load("VF-F01-04_LBU3",     F3_100, 32'h103, RAW_MIX, JUNK, DEV_SRAM, 4'b1000, RAW_MIX, 32'h0000_0080);
        direct_load("VF-F01-05_LH0",      F3_001, 32'h100, RAW_MIX, JUNK, DEV_SRAM, 4'b0011, RAW_MIX, 32'hFFFF_C35A);
        direct_load("VF-F01-05_LH2",      F3_001, 32'h102, RAW_MIX, JUNK, DEV_SRAM, 4'b1100, RAW_MIX, 32'hFFFF_807F);
        direct_load("VF-F01-06_LHU0",     F3_101, 32'h100, RAW_MIX, JUNK, DEV_SRAM, 4'b0011, RAW_MIX, 32'h0000_C35A);
        direct_load("VF-F01-06_LHU2",     F3_101, 32'h102, RAW_MIX, JUNK, DEV_SRAM, 4'b1100, RAW_MIX, 32'h0000_807F);
        direct_load("VF-F01-07_LW_UART",  F3_010, 32'h4000_0000, JUNK, 32'hA5, DEV_UART, 4'b1111, 32'hA5, 32'h0000_00A5);
        direct_load("VF-F01-07_LB_UART",  F3_000, 32'h4000_0000, JUNK, 32'hA5, DEV_UART, 4'b0001, 32'hA5, 32'hFFFF_FFA5);
        direct_load("VF-F01-07_LBU_UART", F3_100, 32'h4000_0000, JUNK, 32'hA5, DEV_UART, 4'b0001, 32'hA5, 32'h0000_00A5);
        direct_load("VF-F01-08_LH_8000",  F3_001, 32'h100, RAW_EXT, JUNK, DEV_SRAM, 4'b0011, RAW_EXT, 32'hFFFF_8000);
        direct_load("VF-F01-08_LH_7FFF",  F3_001, 32'h102, RAW_EXT, JUNK, DEV_SRAM, 4'b1100, RAW_EXT, 32'h0000_7FFF);
        direct_load("VF-F01-08_LB_FF",    F3_000, 32'h100, 32'hFFFF_FFFF, JUNK, DEV_SRAM, 4'b0001, 32'hFFFF_FFFF, 32'hFFFF_FFFF);
        direct_load("VF-F01-08_LBU_FF",   F3_100, 32'h100, 32'hFFFF_FFFF, JUNK, DEV_SRAM, 4'b0001, 32'hFFFF_FFFF, 32'h0000_00FF);
        direct_load("VF-F01-09_LW_BASE",  F3_010, 32'h000, 32'h0, JUNK, DEV_SRAM, 4'b1111, 32'h0, 32'h0);
        direct_load("VF-F01-09_LW_LAST",  F3_010, 32'hFFC, 32'hFFFF_FFFF, JUNK, DEV_SRAM, 4'b1111, 32'hFFFF_FFFF, 32'hFFFF_FFFF);
        direct_load("VF-F01-10_UNMAP",    F3_010, 32'h1000_0000, RAW_MIX, JUNK, DEV_NONE, 4'b1111, 32'h0, 32'h0);
        direct_load("VF-F01-14_UNMAP2",   F3_010, 32'h4000_2000, RAW_MIX, JUNK, DEV_NONE, 4'b1111, 32'h0, 32'h0);
        direct_load("VF-F01-15_GPIO",     F3_010, 32'h4000_1000, RAW_MIX, JUNK, DEV_GPIO, 4'b1111, 32'h0, 32'h0);
        direct_load("VF-F01-17_F3_BAD",   F3_011, 32'h100, RAW_MIX, JUNK, DEV_SRAM, 4'b0000, RAW_MIX, 32'h0);
        direct_load("VF-F01-18_NO_ACC",   F3_010, 32'h100, RAW_MIX, JUNK, DEV_NONE, 4'b1111, 32'h0, 32'h0, 0);
    endfunction

    function void build_direct_tests();
        direct_f01();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     LSU_LOAD FINAL REPORT");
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
