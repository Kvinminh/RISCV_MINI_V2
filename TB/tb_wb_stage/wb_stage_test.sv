class wb_stage_test;

    wb_stage_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual wb_stage_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    function void direct_apply(string name, logic [1:0] sel, bit reg_en, int rd,
                               logic [31:0] pc4, logic [31:0] alu, logic [31:0] mem, logic [31:0] e_data);
        wb_stage_txn t = new();
        t.name = name;
        t.reg_wb.pc_4           = pc4;
        t.reg_wb.alu_result     = alu;
        t.reg_wb.mem_rdata      = mem;
        t.reg_wb.rd_addr        = riscv_reg_e'(rd);
        t.reg_wb.wb_ctrl.reg_en = reg_en;
        t.reg_wb.wb_ctrl.sel_wb = wb_sel_e'(sel);
        t.has_direct = 1;
        t.direct.wb.reg_en  = reg_en;
        t.direct.wb.rd_addr = riscv_reg_e'(rd);
        t.direct.wb.rd_data = e_data;
        env.agents.generator.add_direct(t);
    endfunction

    // Ba nguồn luôn khác nhau, để chọn nhầm nguồn là lộ ngay
    function void direct_f01();
        direct_apply("VF-F01-01_PC4",      PC4_MEM,   1, 1,  32'h0000_1004, 32'hAAAA_0001, 32'hBBBB_0002, 32'h0000_1004);
        direct_apply("VF-F01-02_ALU",      ALU_MEM,   1, 3,  32'h0000_1004, 32'hAAAA_0001, 32'hBBBB_0002, 32'hAAAA_0001);
        direct_apply("VF-F01-03_MEM",      MEM_RDATA, 1, 31, 32'h0000_1004, 32'hAAAA_0001, 32'hBBBB_0002, 32'hBBBB_0002);
        direct_apply("VF-F01-04_NO_EN",    ALU_MEM,   0, 3,  32'h0000_1004, 32'hAAAA_0001, 32'hBBBB_0002, 32'hAAAA_0001);
        direct_apply("VF-F01-05_X0",       ALU_MEM,   1, 0,  32'h0000_1004, 32'hAAAA_0001, 32'hBBBB_0002, 32'hAAAA_0001);
        direct_apply("VF-F01-06_SEL_BAD",  2'b11,     1, 3,  32'h0000_1004, 32'hAAAA_0001, 32'hBBBB_0002, 32'h0000_0000);
        direct_apply("VF-F01-07_ALU_0",    ALU_MEM,   1, 5,  32'hFFFF_FFFC, 32'h0000_0000, 32'hFFFF_FFFF, 32'h0000_0000);
        direct_apply("VF-F01-08_MEM_FF",   MEM_RDATA, 1, 5,  32'h0000_0000, 32'h0000_0000, 32'hFFFF_FFFF, 32'hFFFF_FFFF);
    endfunction

    // Quét đủ 32 thanh ghi đích
    function void direct_f02();
        for (int r = 0; r < 32; r++)
            direct_apply($sformatf("VF-F02-%0d", r), ALU_MEM, 1, r, 32'h4, 32'h100 + r, 32'h0, 32'h100 + r);
    endfunction

    function void build_direct_tests();
        direct_f01();
        direct_f02();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     WB_STAGE FINAL REPORT");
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
