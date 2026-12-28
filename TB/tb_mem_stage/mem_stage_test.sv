class mem_stage_test;

    mem_stage_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual mem_stage_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    localparam logic [31:0] RAW_MIX = 32'h807F_C35A;
    localparam logic [31:0] JUNK    = 32'hDEAD_BEEF;
    localparam logic [31:0] WVAL    = 32'h1122_3344;

    function mem_stage_txn base(string name, f3_e f3, logic [31:0] alu, bit re, bit wri, bit reg_en, wb_sel_e sel, int rd);
        mem_stage_txn t = new();
        t.name = name;
        t.reg_mem = '0;
        t.reg_mem.f3        = f3;
        t.reg_mem.pc_4      = 32'h0000_1004;
        t.reg_mem.alu       = alu;
        t.reg_mem.rs2_data  = WVAL;
        t.reg_mem.rd_addr   = riscv_reg_e'(rd);
        t.reg_mem.extension = !f3[2];
        t.reg_mem.mem_ctrl.dmem_re  = re;
        t.reg_mem.mem_ctrl.dmem_wri = wri;
        t.reg_mem.wb_ctrl.reg_en    = reg_en;
        t.reg_mem.wb_ctrl.sel_wb    = sel;
        t.sram_rdata = JUNK;
        t.uart_rdata = JUNK;

        // Phần luôn đi thẳng: kiểm tra trong mọi VR
        t.has_direct  = 1;
        t.direct      = '0;
        t.direct_mask = '0;
        t.direct.mem_reg.pc_4           = 32'h0000_1004; t.direct_mask.mem_reg.pc_4       = '1;
        t.direct.mem_reg.alu_result     = alu;           t.direct_mask.mem_reg.alu_result = '1;
        t.direct.mem_reg.rd_addr        = riscv_reg_e'(rd);
        t.direct_mask.mem_reg.rd_addr   = riscv_reg_e'(5'h1F);
        t.direct.mem_reg.wb_ctrl.reg_en = reg_en;        t.direct_mask.mem_reg.wb_ctrl.reg_en = 1;
        t.direct.for_mem_reg.rd_addr    = riscv_reg_e'(rd);
        t.direct.for_mem_reg.mem_re     = re;
        t.direct.for_mem_reg.reg_en     = reg_en;        t.direct_mask.for_mem_reg = '1;
        t.direct_mask.dev_sel           = dev_sel_e'(8'hFF);
        t.direct_mask.sram_we           = 1;
        t.direct_mask.uart_tx_valid     = 1;
        return t;
    endfunction

    function void direct_load(string name, f3_e f3, logic [31:0] addr, logic [31:0] sram, logic [31:0] uart,
                              dev_sel_e e_dev, logic [31:0] e_rdata);
        mem_stage_txn t = base(name, f3, addr, 1, 0, 1, MEM_RDATA, 3);
        t.sram_rdata = sram;
        t.uart_rdata = uart;
        t.direct.dev_sel           = e_dev;
        t.direct.mem_reg.mem_rdata = e_rdata; t.direct_mask.mem_reg.mem_rdata = '1;
        env.agents.generator.add_direct(t);
    endfunction

    function void direct_store(string name, f3_e f3, logic [31:0] addr, dev_sel_e e_dev, logic [3:0] e_mask, logic [31:0] e_wdata);
        mem_stage_txn t = base(name, f3, addr, 0, 1, 0, ALU_MEM, 3);
        t.direct.dev_sel       = e_dev;
        t.direct.sram_we       = (e_dev == DEV_SRAM);
        t.direct.sram_mask     = e_mask;   t.direct_mask.sram_mask    = '1;
        t.direct.sram_wdata    = e_wdata;  t.direct_mask.sram_wdata   = '1;
        t.direct.uart_tx_valid = (e_dev == DEV_UART);
        t.direct.uart_tx_data  = 8'h44;    t.direct_mask.uart_tx_data = '1;
        env.agents.generator.add_direct(t);
    endfunction

    // Lệnh không truy cập bộ nhớ: dev_sel = NONE, không ghi gì
    function void direct_pass(string name, logic [31:0] alu, bit reg_en, wb_sel_e sel, int rd);
        mem_stage_txn t = base(name, F3_000, alu, 0, 0, reg_en, sel, rd);
        t.direct.dev_sel = DEV_NONE;
        env.agents.generator.add_direct(t);
    endfunction

    function void direct_f01();
        direct_load("VF-F01-01_LW",       F3_010, 32'h100, RAW_MIX, JUNK, DEV_SRAM, 32'h807F_C35A);
        direct_load("VF-F01-02_LB0",      F3_000, 32'h100, RAW_MIX, JUNK, DEV_SRAM, 32'h0000_005A);
        direct_load("VF-F01-03_LB1",      F3_000, 32'h101, RAW_MIX, JUNK, DEV_SRAM, 32'hFFFF_FFC3);
        direct_load("VF-F01-03_LB3",      F3_000, 32'h103, RAW_MIX, JUNK, DEV_SRAM, 32'hFFFF_FF80);
        direct_load("VF-F01-04_LBU3",     F3_100, 32'h103, RAW_MIX, JUNK, DEV_SRAM, 32'h0000_0080);
        direct_load("VF-F01-05_LH2",      F3_001, 32'h102, RAW_MIX, JUNK, DEV_SRAM, 32'hFFFF_807F);
        direct_load("VF-F01-06_LHU2",     F3_101, 32'h102, RAW_MIX, JUNK, DEV_SRAM, 32'h0000_807F);
        direct_load("VF-F01-07_LB_UART",  F3_000, 32'h4000_0000, JUNK, 32'hA5, DEV_UART, 32'hFFFF_FFA5);
        direct_load("VF-F01-07_LBU_UART", F3_100, 32'h4000_0000, JUNK, 32'hA5, DEV_UART, 32'h0000_00A5);
        direct_load("VF-F01-09_LW_LAST",  F3_010, 32'hFFC, 32'hFFFF_FFFF, JUNK, DEV_SRAM, 32'hFFFF_FFFF);
        direct_load("VF-F01-10_UNMAP",    F3_010, 32'h1000_0000, RAW_MIX, JUNK, DEV_NONE, 32'h0);
        direct_load("VF-F01-15_GPIO",     F3_010, 32'h4000_1000, RAW_MIX, JUNK, DEV_GPIO, 32'h0);
    endfunction

    function void direct_f02();
        direct_store("VF-F02-01_SW",       F3_010, 32'h100, DEV_SRAM, 4'b1111, 32'h1122_3344);
        direct_store("VF-F02-02_SB1",      F3_000, 32'h101, DEV_SRAM, 4'b0010, 32'h2233_4400);
        direct_store("VF-F02-02_SB3",      F3_000, 32'h103, DEV_SRAM, 4'b1000, 32'h4400_0000);
        direct_store("VF-F02-03_SH2",      F3_001, 32'h102, DEV_SRAM, 4'b1100, 32'h3344_0000);
        direct_store("VF-F02-04_SB_UART",  F3_000, 32'h4000_0000, DEV_UART, 4'b0000, 32'h1122_3344);
        direct_store("VF-F02-05_SW_UNMAP", F3_010, 32'h1000_0000, DEV_NONE, 4'b0000, 32'h1122_3344);
        direct_store("VF-F02-05_SW_GPIO",  F3_010, 32'h4000_1000, DEV_GPIO, 4'b0000, 32'h1122_3344);
    endfunction

    function void direct_f03_f04();
        direct_pass("VF-F03-01_ALU",   32'h0000_0077, 1, ALU_MEM, 3);
        direct_pass("VF-F03-02_PC4",   32'h0000_0000, 1, PC4_MEM, 1);
        direct_pass("VF-F03-06_X0",    32'h0000_0077, 1, ALU_MEM, 0);
        direct_pass("VF-F04-06_NOP",   32'h0000_0000, 0, ALU_MEM, 0);
        // Kết quả ALU trông giống địa chỉ UART nhưng lệnh không phải load/store
        direct_pass("VF-F04-07_ALU_UART", 32'h4000_0000, 1, ALU_MEM, 3);
    endfunction

    function void build_direct_tests();
        direct_f01();
        direct_f02();
        direct_f03_f04();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     MEM_STAGE FINAL REPORT");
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
