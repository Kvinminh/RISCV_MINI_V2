class if_stage_test;

    if_stage_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual if_stage_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    // e_pc = PC nhìn thấy TRONG chu kỳ này (kết quả của các txn trước đó)
    function void direct_apply(
        string       name,
        logic        rst_n, stall, jal, jalr, br_en, br_taken,
        logic [31:0] pc_jump,
        logic [31:0] ins,
        logic [31:0] e_pc,
        logic [31:0] e_pc4
    );
        if_stage_txn t = new();
        t.name       = name;
        t.rst_n      = rst_n;
        t.stall_pc   = stall;
        t.jump       = {jal, jalr, br_en, br_taken, pc_jump};
        t.ins        = ins;
        t.has_direct = 1;
        t.direct     = {e_pc, e_pc4, ins};      // pc_cur, pc_4, ins
        env.agents.generator.add_direct(t);
    endfunction

    // VR-F01: chọn PC kế tiếp
    function void direct_pc_next();
        //                         rst st jal jr be bt  pc_jump       ins           PC            PC+4
        direct_apply("VR-F02-1a_RESET",  0, 0, 0, 0, 0, 0, 32'h0000_0000, 32'h0000_0013, 32'h0000_0000, 32'h0000_0004);
        // VR-F01-1/2: không nhảy thì PC tăng 4
        direct_apply("VR-F01-1_SEQ0",    1, 0, 0, 0, 0, 0, 32'h0000_0000, 32'hAAAA_AAAA, 32'h0000_0000, 32'h0000_0004);
        direct_apply("VR-F01-1_SEQ1",    1, 0, 0, 0, 0, 0, 32'h0000_1000, 32'h5555_5555, 32'h0000_0004, 32'h0000_0008);
        direct_apply("VR-F01-2_SEQ2",    1, 0, 0, 0, 0, 0, 32'h0000_1000, 32'hFFFF_FFFF, 32'h0000_0008, 32'h0000_000C);
        // VR-F01-3: jal, jalr, branch taken
        direct_apply("VR-F01-3_JAL",     1, 0, 1, 0, 0, 0, 32'h0000_1000, 32'h0000_0013, 32'h0000_000C, 32'h0000_0010);
        direct_apply("VR-F01-3_JALR",    1, 0, 0, 1, 0, 0, 32'h0000_2000, 32'h0000_0013, 32'h0000_1000, 32'h0000_1004);
        direct_apply("VR-F01-3_BR_T",    1, 0, 0, 0, 1, 1, 32'h0000_3000, 32'h0000_0013, 32'h0000_2000, 32'h0000_2004);
        // VR-F01-4: branch không taken; br_taken mà không phải branch
        direct_apply("VR-F01-4_BR_NT",   1, 0, 0, 0, 1, 0, 32'h0000_4000, 32'h0000_0013, 32'h0000_3000, 32'h0000_3004);
        direct_apply("VR-F01-4_NOT_BR",  1, 0, 0, 0, 0, 1, 32'h0000_4000, 32'h0000_0013, 32'h0000_3004, 32'h0000_3008);
        // VR-F01-5: PC cuối vùng nhớ, PC + 4 quay về 0
        direct_apply("VR-F01-5_TO_LAST", 1, 0, 1, 0, 0, 0, 32'hFFFF_FFFC, 32'h0000_0013, 32'h0000_3008, 32'h0000_300C);
        direct_apply("VR-F01-5_WRAP",    1, 0, 0, 0, 0, 0, 32'h0000_0000, 32'h0000_0013, 32'hFFFF_FFFC, 32'h0000_0000);
        direct_apply("VR-F01-5_AFTER",   1, 0, 1, 0, 0, 0, 32'h0000_2000, 32'h0000_0013, 32'h0000_0000, 32'h0000_0004);
    endfunction

    // VR-F02: thanh ghi PC (stall, reset)
    function void direct_pc_state();
        direct_apply("VR-F02-2_HOLD",    1, 1, 0, 0, 0, 0, 32'h0000_0000, 32'h0000_0013, 32'h0000_2000, 32'h0000_2004);
        direct_apply("VR-F02-2_HOLD_JAL",1, 1, 1, 0, 0, 0, 32'h0000_5000, 32'h0000_0013, 32'h0000_2000, 32'h0000_2004);
        direct_apply("VR-F02-2_HOLD_BR", 1, 1, 0, 0, 1, 1, 32'h0000_6000, 32'h0000_0013, 32'h0000_2000, 32'h0000_2004);
        direct_apply("VR-F02-2_RELEASE", 1, 0, 0, 0, 0, 0, 32'h0000_0000, 32'h0000_0013, 32'h0000_2000, 32'h0000_2004);
        direct_apply("VR-F02-2_RUN",     1, 0, 0, 0, 0, 0, 32'h0000_0000, 32'h0000_0013, 32'h0000_2004, 32'h0000_2008);
        // Reset thắng cả jump lẫn stall
        direct_apply("VR-F02-1b_RST_JAL",0, 0, 1, 0, 0, 0, 32'h0000_7000, 32'h0000_0013, 32'h0000_0000, 32'h0000_0004);
        direct_apply("VR-F02-1c_RST_STL",0, 1, 0, 0, 0, 0, 32'h0000_0000, 32'h0000_0013, 32'h0000_0000, 32'h0000_0004);
        direct_apply("VR-F02-1d_AFTER",  1, 0, 0, 0, 0, 0, 32'h0000_0000, 32'h0000_0013, 32'h0000_0000, 32'h0000_0004);
        direct_apply("VR-F02-1e_RUN",    1, 0, 0, 0, 0, 0, 32'h0000_0000, 32'h0000_0013, 32'h0000_0004, 32'h0000_0008);
    endfunction

    function void build_direct_tests();
        direct_pc_next();
        direct_pc_state();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     IF_STAGE FINAL REPORT");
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
