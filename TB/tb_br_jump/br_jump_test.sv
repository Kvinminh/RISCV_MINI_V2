class br_jump_test;

    br_jump_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual br_jump_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    localparam logic [31:0] RS1V = 32'h0000_0011;     // rs1 từ regfile
    localparam logic [31:0] RS2V = 32'h0000_0022;     // rs2 từ regfile
    localparam logic [31:0] EXV  = 32'hAAAA_0001;
    localparam logic [31:0] MEMV = 32'hBBBB_0002;
    localparam logic [31:0] WBV  = 32'hCCCC_0003;

    function br_jump_txn base(string name);
        br_jump_txn t = new();
        t.name = name;
        t.rs1_data = RS1V; t.rs2_data = RS2V;
        t.alu_ex = EXV; t.alu_mem = MEMV; t.alu_wb = WBV;
        t.for_id_a = RS1_DATA_ID; t.for_id_b = RS2_DATA_ID;
        t.f3 = F3_000; t.br_en = 0; t.jalr = 0;
        t.pc_cur = 32'h0000_1000; t.imm = '0;
        t.has_direct = 1; t.direct = '0; t.direct_mask = '0;
        return t;
    endfunction

    // Mux toán hạng so sánh
    function void direct_mux(string name, for_sel_e sa, for_sel_e sb, logic [31:0] e_a, logic [31:0] e_b);
        br_jump_txn t = base(name);
        t.for_id_a = sa; t.for_id_b = sb;
        t.direct.compare_a = e_a; t.direct_mask.compare_a = '1;
        t.direct.compare_b = e_b; t.direct_mask.compare_b = '1;
        env.agents.generator.add_direct(t);
    endfunction

    // So sánh branch
    function void direct_br(string name, f3_e f3, logic [31:0] a, logic [31:0] b, bit br_en, bit e_taken);
        br_jump_txn t = base(name);
        t.rs1_data = a; t.rs2_data = b; t.f3 = f3; t.br_en = br_en;
        t.direct.br_taken = e_taken; t.direct_mask.br_taken = 1'b1;
        env.agents.generator.add_direct(t);
    endfunction

    // Địa chỉ nhảy
    function void direct_jump(string name, bit jalr, for_sel_e sa, logic [31:0] src, logic [31:0] imm, logic [31:0] e_pc);
        br_jump_txn t = base(name);
        t.jalr = jalr; t.for_id_a = sa; t.imm = imm;
        if (!jalr)                  t.pc_cur   = src;
        else if (sa == RD_DATA_EX)  t.alu_ex   = src;
        else if (sa == RD_DATA_MEM) t.alu_mem  = src;
        else if (sa == RD_DATA_WB)  t.alu_wb   = src;
        else                        t.rs1_data = src;
        t.direct.pc_jump = e_pc; t.direct_mask.pc_jump = '1;
        env.agents.generator.add_direct(t);
    endfunction

    // VF-F02: mux_br_compare
    function void direct_f02();
        direct_mux("VF-F02-01_ID_ID",   RS1_DATA_ID, RS2_DATA_ID, RS1V, RS2V);
        direct_mux("VF-F02-02_EX_ID",   RD_DATA_EX,  RS2_DATA_ID, EXV,  RS2V);
        direct_mux("VF-F02-03_MEM_ID",  RD_DATA_MEM, RS2_DATA_ID, MEMV, RS2V);
        direct_mux("VF-F02-04_WB_ID",   RD_DATA_WB,  RS2_DATA_ID, WBV,  RS2V);
        direct_mux("VF-F02-05_ID_EX",   RS1_DATA_ID, RD_DATA_EX,  RS1V, EXV);
        direct_mux("VF-F02-06_ID_MEM",  RS1_DATA_ID, RD_DATA_MEM, RS1V, MEMV);
        direct_mux("VF-F02-07_ID_WB",   RS1_DATA_ID, RD_DATA_WB,  RS1V, WBV);
        direct_mux("VF-F02-12_EX_EX",   RD_DATA_EX,  RD_DATA_EX,  EXV,  EXV);
        direct_mux("VF-F02-13_EX_WB",   RD_DATA_EX,  RD_DATA_WB,  EXV,  WBV);
        direct_mux("VF-F02-14_WB_MEM",  RD_DATA_WB,  RD_DATA_MEM, WBV,  MEMV);
        // Sel không hợp lệ: ra 0 để lộ lỗi
        direct_mux("VF-F02-15_BAD_SEL", RS2_DATA_ID, RS1_DATA_ID, 32'h0, 32'h0);
    endfunction

    // VF-F03: br_compare
    function void direct_f03();
        direct_br("VF-F03-01_BEQ_eq",    F3_000, 32'h5, 32'h5, 1, 1);
        direct_br("VF-F03-02_BEQ_ne",    F3_000, 32'h5, 32'h6, 1, 0);
        direct_br("VF-F03-03_BNE_eq",    F3_001, 32'h5, 32'h5, 1, 0);
        direct_br("VF-F03-04_BNE_ne",    F3_001, 32'h5, 32'h6, 1, 1);
        direct_br("VF-F03-05_BLT_neg",   F3_100, 32'h8000_0000, 32'h1, 1, 1);
        direct_br("VF-F03-06_BLT_pos",   F3_100, 32'h1, 32'h8000_0000, 1, 0);
        direct_br("VF-F03-07_BGE_pos",   F3_101, 32'h1, 32'h8000_0000, 1, 1);
        direct_br("VF-F03-08_BGE_neg",   F3_101, 32'h8000_0000, 32'h1, 1, 0);
        direct_br("VF-F03-09_BLTU_big",  F3_110, 32'h8000_0000, 32'h1, 1, 0);
        direct_br("VF-F03-10_BLTU_small",F3_110, 32'h1, 32'h8000_0000, 1, 1);
        direct_br("VF-F03-11_BGEU_big",  F3_111, 32'hFFFF_FFFF, 32'h0, 1, 1);
        direct_br("VF-F03-12_BGEU_small",F3_111, 32'h0, 32'hFFFF_FFFF, 1, 0);
        direct_br("VF-F03-13_BLT_m1_0",  F3_100, 32'hFFFF_FFFF, 32'h0, 1, 1);
        direct_br("VF-F03-14_BGE_0_m1",  F3_101, 32'h0, 32'hFFFF_FFFF, 1, 1);
        direct_br("VF-F03-15_BLT_eq",    F3_100, 32'h5, 32'h5, 1, 0);
        direct_br("VF-F03-16_BGE_eq",    F3_101, 32'h5, 32'h5, 1, 1);
        direct_br("VF-F03-17_BLTU_m1",   F3_110, 32'hFFFF_FFFF, 32'hFFFF_FFFE, 1, 0);
        direct_br("VF-F03-18_NOT_BR",    F3_000, 32'h5, 32'h5, 0, 0);
        direct_br("VF-F03-19_NOT_BR",    F3_100, 32'h1, 32'h2, 0, 0);
        direct_br("VF-F03-20_F3_010",    F3_010, 32'h5, 32'h5, 1, 0);
        direct_br("VF-F03-21_F3_011",    F3_011, 32'h5, 32'h6, 1, 0);
    endfunction

    // VF-F04, VF-F05: địa chỉ nhảy
    function void direct_f04_f05();
        direct_jump("VF-F04-01_JALR_ID",   1, RS1_DATA_ID, 32'h0000_0010, 32'h4, 32'h0000_0014);
        direct_jump("VF-F04-02_JALR_EX",   1, RD_DATA_EX,  32'h0000_2000, 32'h4, 32'h0000_2004);
        direct_jump("VF-F04-03_JALR_MEM",  1, RD_DATA_MEM, 32'h0000_3000, 32'h4, 32'h0000_3004);
        direct_jump("VF-F04-04_JALR_WB",   1, RD_DATA_WB,  32'h0000_4000, 32'h4, 32'h0000_4004);
        direct_jump("VF-F04-06_JALR_NEG",  1, RD_DATA_EX,  32'h0000_2000, 32'hFFFF_F800, 32'h0000_1800);
        direct_jump("VF-F04-07_JAL_FWD",   0, RD_DATA_EX,  32'h0000_1000, 32'h0000_0FFE, 32'h0000_1FFE);
        direct_jump("VF-F05-02_PC_P4",     0, RS1_DATA_ID, 32'h0000_1000, 32'h4, 32'h0000_1004);
        direct_jump("VF-F05-03_PC_M2",     0, RS1_DATA_ID, 32'h0000_1000, 32'hFFFF_FFFE, 32'h0000_0FFE);
        direct_jump("VF-F05-04_PC_WRAP",   0, RS1_DATA_ID, 32'hFFFF_FFFC, 32'h8, 32'h0000_0004);
        direct_jump("VF-F05-06_JALR_ODD",  1, RD_DATA_EX,  32'h0000_1001, 32'h0, 32'h0000_1000);
        direct_jump("VF-F05-07_JALR_WRAP", 1, RD_DATA_EX,  32'hFFFF_FFFF, 32'hFFFF_F800, 32'hFFFF_F7FE);
        direct_jump("VF-F05-08_JALR_BIG",  1, RD_DATA_EX,  32'h8000_0000, 32'h7FF, 32'h8000_07FE);
    endfunction

    function void build_direct_tests();
        direct_f02();
        direct_f03();
        direct_f04_f05();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     BR_JUMP FINAL REPORT");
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
