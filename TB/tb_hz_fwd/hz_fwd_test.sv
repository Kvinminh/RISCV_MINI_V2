class hz_fwd_test;

    hz_fwd_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual hz_fwd_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    function hz_fwd_txn mk_txn(
        logic rs1_u = 0, int rs1 = 0,
        logic rs2_u = 0, int rs2 = 0,
        logic jump  = 0, logic br = 0, logic brt = 0,
        int   rd_ex  = 0, logic ex_en  = 0, logic ex_mre  = 0,
        int   rd_mem = 0, logic mem_en = 0, logic mem_mre = 0,
        int   rd_wb  = 0, logic wb_en = 0
    );
        hz_fwd_txn t = new();
        t.for_info_wb  = '0;
        t.for_info_wb.rd_addr = riscv_reg_e'(rd_wb);
        t.for_info_wb.reg_en  = wb_en;
        t.rs1_used     = rs1_u;  t.rs1_addr = riscv_reg_e'(rs1);
        t.rs2_used     = rs2_u;  t.rs2_addr = riscv_reg_e'(rs2);
        t.jump_en      = jump;   t.br_en    = br;   t.br_taken = brt;
        t.for_info_ex.rd_addr  = riscv_reg_e'(rd_ex);
        t.for_info_ex.reg_en   = ex_en;
        t.for_info_ex.mem_re   = ex_mre;
        t.for_info_mem.rd_addr = riscv_reg_e'(rd_mem);
        t.for_info_mem.reg_en  = mem_en;
        t.for_info_mem.mem_re  = mem_mre;
        return t;
    endfunction

    // Chỉ kiểm tra hazard. s = stall, f = flush IF/ID
    function void direct_hzd(string name, hz_fwd_txn t, bit s, bit f);
        t.name       = name;
        t.has_direct = 1;
        t.direct     = '0;
        t.direct.hzd_ctrl.stall_pc    = s;
        t.direct.hzd_ctrl.stall_if_id = s;
        t.direct.hzd_ctrl.flush_id_ex = s;
        t.direct.hzd_ctrl.flush_if_id = f;
        t.direct_mask          = '0;
        t.direct_mask.hzd_ctrl = '1;
        env.agents.generator.add_direct(t);
    endfunction

    // Chỉ kiểm tra forward
    function void direct_fwd(string name, hz_fwd_txn t, for_sel_e id_a, for_sel_e id_b, forward_e ex_a, forward_e ex_b);
        t.name        = name;
        t.has_direct  = 1;
        t.direct.hzd_ctrl      = '0;
        t.direct.for_id_a      = id_a;
        t.direct.for_id_b      = id_b;
        t.direct.for_ex_a      = ex_a;
        t.direct.for_ex_b      = ex_b;
        t.direct_mask          = '1;
        t.direct_mask.hzd_ctrl = '0;
        env.agents.generator.add_direct(t);
    endfunction

    function void direct_f01();
        direct_hzd("VF-F01-1a", mk_txn(.rs1_u(0), .rs1(5), .rs2_u(1), .rs2(3),
                 .rd_ex(5), .ex_en(1), .ex_mre(1)), 0, 0);
        direct_hzd("VF-F01-1b", mk_txn(.rs1_u(1), .rs1(3), .rs2_u(0), .rs2(5),
                 .rd_ex(5), .ex_en(1), .ex_mre(1)), 0, 0);

        direct_hzd("VF-F01-2a", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(0), .ex_mre(1)), 0, 0);
        direct_hzd("VF-F01-2b", mk_txn(.rs2_u(1), .rs2(5), .rd_ex(5),
                 .ex_en(0), .ex_mre(1)), 0, 0);

        direct_hzd("VF-F01-3a", mk_txn(.rs1_u(1), .rs1(5), .rd_mem(5),
                 .mem_en(0), .mem_mre(1), .br(1)), 0, 0);
        direct_hzd("VF-F01-3b", mk_txn(.rs2_u(1), .rs2(5), .rd_mem(5),
                 .mem_en(0), .mem_mre(1), .br(1)), 0, 0);

        direct_hzd("VF-F01-4a", mk_txn(.rs1_u(1), .rs1(0), .rd_ex(0),
                 .ex_en(1), .ex_mre(1)), 0, 0);
        direct_hzd("VF-F01-4b", mk_txn(.rs2_u(1), .rs2(0), .rd_ex(0),
                 .ex_en(1), .ex_mre(1)), 0, 0);

        direct_hzd("VF-F01-5a", mk_txn(.rs1_u(1), .rs1(0), .rd_mem(0),
                 .mem_en(1), .mem_mre(1), .br(1)), 0, 0);
        direct_hzd("VF-F01-5b", mk_txn(.rs2_u(1), .rs2(0), .rd_mem(0),
                 .mem_en(1), .mem_mre(1), .br(1)), 0, 0);

        direct_hzd("VF-F01-6",  mk_txn(.rs1_u(1), .rs1(5), .rd_ex(7),
                 .ex_en(1), .ex_mre(1)), 0, 0);
        direct_hzd("VF-F01-7",  mk_txn(.rs2_u(1), .rs2(5), .rd_ex(7),
                 .ex_en(1), .ex_mre(1)), 0, 0);

        direct_hzd("VF-F01-8",  mk_txn(.rs1_u(1), .rs1(5), .rd_mem(7),
                 .mem_en(1), .mem_mre(1), .br(1)), 0, 0);
        direct_hzd("VF-F01-9",  mk_txn(.rs2_u(1), .rs2(5), .rd_mem(7),
                 .mem_en(1), .mem_mre(1), .br(1)), 0, 0);

        direct_hzd("VF-F01-10", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(0)), 0, 0);

        direct_hzd("VF-F01-11a", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1), .jump(0)), 1, 0);
        direct_hzd("VF-F01-11b", mk_txn(.rs2_u(1), .rs2(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1), .jump(1)), 1, 0);

        direct_hzd("VF-F01-12a", mk_txn(.rs1_u(1), .rs1(5), .rd_mem(5),
                 .mem_en(1), .mem_mre(1), .rd_ex(9), .ex_en(1), .ex_mre(0)), 0, 0);
        direct_hzd("VF-F01-12b", mk_txn(.rs2_u(1), .rs2(5), .rd_mem(5),
                 .mem_en(1), .mem_mre(1), .rd_ex(9), .ex_en(1), .ex_mre(1)), 0, 0);

        direct_hzd("VF-F01-13a", mk_txn(.rs1_u(1), .rs1(5), .rd_mem(5),
                 .mem_en(1), .mem_mre(1), .jump(0)), 0, 0);
        direct_hzd("VF-F01-13b", mk_txn(.rs1_u(1), .rs1(5), .rd_mem(5),
                 .mem_en(1), .mem_mre(1), .jump(1)), 1, 0);
    endfunction

    function void direct_f02();
        direct_hzd("VF-F02-1a", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1)), 1, 0);
        direct_hzd("VF-F02-1b", mk_txn(.rs2_u(1), .rs2(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1)), 1, 0);
    endfunction

    function void direct_f03();
        direct_hzd("VF-F03-1a", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(0), .jump(1)), 1, 0);   // br2alu_ex
        direct_hzd("VF-F03-1b", mk_txn(.rs2_u(1), .rs2(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(0), .br(1), .brt(1)), 1, 0);   // br2alu_ex
        direct_hzd("VF-F03-1c", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1), .br(1), .brt(1)), 1, 0);   // br2load_ex
    endfunction

    function void direct_f04();
        direct_hzd("VF-F04-1a", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1), .jump(1)), 1, 0);
        direct_hzd("VF-F04-1b", mk_txn(.rs2_u(1), .rs2(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1), .br(1), .brt(1)), 1, 0);
    endfunction

    function void direct_f05();
        direct_hzd("VF-F05-1a", mk_txn(.rs1_u(1), .rs1(5), .rd_mem(5),
                 .mem_en(1), .mem_mre(1), .rd_ex(9), .ex_en(1), .ex_mre(1),
                 .jump(1)), 1, 0);
        direct_hzd("VF-F05-1b", mk_txn(.rs1_u(1), .rs1(5), .rd_mem(5),
                 .mem_en(1), .mem_mre(0), .rd_ex(9), .ex_en(1), .ex_mre(1),
                 .jump(1)), 0, 1);
        direct_hzd("VF-F05-1c", mk_txn(.rs2_u(1), .rs2(5), .rd_mem(5),
                 .mem_en(1), .mem_mre(1), .br(1), .brt(1)), 1, 0);
    endfunction

    function void direct_f06();
        direct_hzd("VF-F06-1a", mk_txn(.rs1_u(1), .rs1(5), .rs2_u(1), .rs2(5),
                 .rd_ex(5), .ex_en(1), .ex_mre(1)), 1, 0);
        direct_hzd("VF-F06-1b", mk_txn(.rs1_u(1), .rs1(5), .rs2_u(1), .rs2(5),
                 .rd_mem(5), .mem_en(1), .mem_mre(1), .br(1)), 1, 0);
        direct_hzd("VF-F06-3a", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5), .ex_en(1),
                 .ex_mre(1), .rd_mem(5), .mem_en(1), .mem_mre(1), .br(1)), 1, 0);
        direct_hzd("VF-F06-3b", mk_txn(.rs2_u(1), .rs2(5), .rd_ex(5), .ex_en(1),
                 .ex_mre(1), .rd_mem(5), .mem_en(1), .mem_mre(1), .br(1)), 1, 0);
        direct_hzd("VF-F06-5",  mk_txn(.rs1_u(1), .rs1(5), .rs2_u(1), .rs2(6),
                 .rd_ex(5), .ex_en(1), .ex_mre(1),
                 .rd_mem(6), .mem_en(1), .mem_mre(1), .br(1)), 1, 0);
    endfunction

    function void direct_f07();
        direct_hzd("VF-F07-1", mk_txn(.rs1_u(1), .rs1(5), .rd_wb(5), .wb_en(1)), 0, 0);

        direct_hzd("VF-F07-2", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5), .ex_en(1), .ex_mre(0),
                 .rd_mem(5), .mem_en(1), .mem_mre(0), .rd_wb(5), .wb_en(1)), 0, 0);

        direct_hzd("VF-F07-3", mk_txn(.rs2_u(1), .rs2(5), .rd_mem(5), .mem_en(1),
                 .mem_mre(0), .rd_wb(5), .wb_en(1)), 0, 0);

        direct_hzd("VF-F07-4", mk_txn(.rs1_u(1), .rs1(0), .rd_ex(0), .ex_en(1),
                 .rd_mem(0), .mem_en(1), .rd_wb(0), .wb_en(1)), 0, 0);
    endfunction

    function void direct_f08();
        direct_hzd("VF-F08-1", mk_txn(.jump(1)), 0, 1);
        direct_hzd("VF-F08-2", mk_txn(.br(1), .brt(1)), 0, 1);
        direct_hzd("VF-F08-3", mk_txn(.br(1), .brt(0)), 0, 0);
        direct_hzd("VF-F08-4", mk_txn(.br(0), .brt(1)), 0, 0);
        direct_hzd("VF-F08-5", mk_txn(.jump(1), .rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1)), 1, 0);
    endfunction

    // VF-F09: thứ tự ưu tiên forward, x5 cho rs1 và x6 cho rs2
    function void direct_f09();
        direct_fwd("VF-F09-1_NONE",    mk_txn(.rs1(5), .rs2(6)), RS1_DATA_ID, RS2_DATA_ID, RD_EX, RD_EX);
        direct_fwd("VF-F09-2_EX",      mk_txn(.rs1(5), .rs2(6), .rd_ex(5), .ex_en(1)), RD_DATA_EX, RS2_DATA_ID, RD_EX, RD_EX);
        direct_fwd("VF-F09-3_MEM",     mk_txn(.rs1(5), .rs2(6), .rd_mem(5), .mem_en(1)), RD_DATA_MEM, RS2_DATA_ID, RD_MEM, RD_EX);
        direct_fwd("VF-F09-4_WB",      mk_txn(.rs1(5), .rs2(6), .rd_wb(5), .wb_en(1)), RD_DATA_WB, RS2_DATA_ID, RD_WB, RD_EX);
        direct_fwd("VF-F09-5_B_EX",    mk_txn(.rs1(5), .rs2(6), .rd_ex(6), .ex_en(1)), RS1_DATA_ID, RD_DATA_EX, RD_EX, RD_EX);
        direct_fwd("VF-F09-6_B_MEM",   mk_txn(.rs1(5), .rs2(6), .rd_mem(6), .mem_en(1)), RS1_DATA_ID, RD_DATA_MEM, RD_EX, RD_MEM);
        direct_fwd("VF-F09-7_B_WB",    mk_txn(.rs1(5), .rs2(6), .rd_wb(6), .wb_en(1)), RS1_DATA_ID, RD_DATA_WB, RD_EX, RD_WB);
        direct_fwd("VF-F09-8_ALL",     mk_txn(.rs1(5), .rs2(5), .rd_ex(5), .ex_en(1), .rd_mem(5), .mem_en(1), .rd_wb(5), .wb_en(1)),
                   RD_DATA_EX, RD_DATA_EX, RD_MEM, RD_MEM);
        direct_fwd("VF-F09-9_MEM_WB",  mk_txn(.rs1(5), .rs2(5), .rd_mem(5), .mem_en(1), .rd_wb(5), .wb_en(1)),
                   RD_DATA_MEM, RD_DATA_MEM, RD_MEM, RD_MEM);
        direct_fwd("VF-F09-10_X0",     mk_txn(.rs1(0), .rs2(0), .rd_ex(0), .ex_en(1), .rd_mem(0), .mem_en(1), .rd_wb(0), .wb_en(1)),
                   RS1_DATA_ID, RS2_DATA_ID, RD_EX, RD_EX);
        direct_fwd("VF-F09-11_NO_EN",  mk_txn(.rs1(5), .rs2(5), .rd_ex(5), .rd_mem(5), .rd_wb(5)),
                   RS1_DATA_ID, RS2_DATA_ID, RD_EX, RD_EX);
    endfunction

    function void build_direct_tests();
        direct_f01();
        direct_f02();
        direct_f03();
        direct_f04();
        direct_f05();
        direct_f06();
        direct_f07();
        direct_f08();
        direct_f09();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     HZ_FWD FINAL REPORT");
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
