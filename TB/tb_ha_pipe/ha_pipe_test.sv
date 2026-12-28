class ha_pipe_test;

    ha_pipe_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual ha_pipe_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    function ha_pipe_txn mk_txn(
        logic rs1_u = 0, int rs1 = 0,
        logic rs2_u = 0, int rs2 = 0,
        logic jump  = 0, logic br = 0, logic brt = 0,
        int   rd_ex  = 0, logic ex_en  = 0, logic ex_mre  = 0,
        int   rd_mem = 0, logic mem_en = 0, logic mem_mre = 0
    );
        ha_pipe_txn t = new();
        t.rst_n   = 1'b1;
        t.pc_next = '0; t.if_reg = '0; t.id_reg = '0; t.ex_reg = '0; t.mem_reg = '0;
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

    // s = stall, f = flush IF/ID
    function hzd_ctrl_t ctrl(bit s, bit f);
        hzd_ctrl_t c;
        c.stall_pc    = s;
        c.stall_if_id = s;
        c.flush_id_ex = s;
        c.flush_if_id = f;
        return c;
    endfunction

    // Chỉ kiểm tra hazard (tổ hợp), không quan tâm thanh ghi
    function void direct_hzd(string name, ha_pipe_txn t, bit s, bit f);
        t.name        = name;
        t.has_direct  = 1;
        t.direct      = '0;
        t.direct.hzd_ctrl      = ctrl(s, f);
        t.direct_mask          = '0;
        t.direct_mask.hzd_ctrl = '1;
        env.agents.generator.add_direct(t);
    endfunction

    // Kiểm tra cả thanh ghi. e_* = giá trị NHÌN THẤY trong chu kỳ này,
    // tức là kết quả của txn ngay trước. b_* = 1 thì thanh ghi toàn bit 1, = 0 thì bằng 0
    function void direct_reg(string name, ha_pipe_txn t, bit rst_n, logic [31:0] pc_next, bit [3:0] din,
                             bit s, bit f, logic [31:0] e_pc, bit b_id, bit b_ex, bit b_mem, bit b_wb);
        t.name       = name;
        t.rst_n      = rst_n;
        t.pc_next    = pc_next;
        t.if_reg     = {$bits(if_id_reg_t){din[3]}};
        t.id_reg     = {$bits(id_ex_reg_t){din[2]}};
        t.ex_reg     = {$bits(ex_mem_reg_t){din[1]}};
        t.mem_reg    = {$bits(mem_wb_reg_t){din[0]}};
        t.has_direct = 1;
        t.direct.hzd_ctrl = ctrl(s, f);
        t.direct.pc_cur   = e_pc;
        t.direct.reg_id   = {$bits(if_id_reg_t){b_id}};
        t.direct.reg_ex   = {$bits(id_ex_reg_t){b_ex}};
        t.direct.reg_mem  = {$bits(ex_mem_reg_t){b_mem}};
        t.direct.reg_wb   = {$bits(mem_wb_reg_t){b_wb}};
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
    endfunction

    function void direct_f02();
        direct_hzd("VF-F02-1a", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1)), 1, 0);
        direct_hzd("VF-F02-1b", mk_txn(.rs2_u(1), .rs2(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1)), 1, 0);
    endfunction

    function void direct_f03();
        direct_hzd("VF-F03-1", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(0), .br(1)), 1, 0);   // br2alu_ex
        direct_hzd("VF-F03-2", mk_txn(.rs2_u(1), .rs2(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(0), .br(1)), 1, 0);   // br2alu_ex
        direct_hzd("VF-F03-3", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1), .br(1)), 1, 0);   // br2load_ex
        direct_hzd("VF-F03-4", mk_txn(.rs2_u(1), .rs2(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1), .br(1)), 1, 0);   // br2load_ex
    endfunction

    function void direct_f04();
        direct_hzd("VF-F04-1", mk_txn(.rs1_u(1), .rs1(5), .rd_mem(5),
                 .mem_en(1), .mem_mre(1), .br(1)), 1, 0);  // br2load_mem
        direct_hzd("VF-F04-2", mk_txn(.rs2_u(1), .rs2(5), .rd_mem(5),
                 .mem_en(1), .mem_mre(1), .br(1)), 1, 0);  // br2load_mem
        direct_hzd("VF-F04-3", mk_txn(.rs1_u(1), .rs1(5), .rd_mem(5),
                 .mem_en(1), .mem_mre(1), .br(0)), 0, 0);  // negative
        direct_hzd("VF-F04-4", mk_txn(.rs1_u(1), .rs1(5), .rd_mem(5),
                 .mem_en(1), .mem_mre(0), .br(1)), 0, 0);  // negative
    endfunction

    function void direct_f05();
        direct_hzd("VF-F05-1", mk_txn(.jump(1)), 0, 1);
        direct_hzd("VF-F05-2", mk_txn(.br(1), .brt(1)), 0, 1);
        direct_hzd("VF-F05-3", mk_txn(.br(1), .brt(0)), 0, 0);
        direct_hzd("VF-F05-4", mk_txn(.br(0), .brt(1)), 0, 0);
        direct_hzd("VF-F05-5", mk_txn(.jump(1), .rs1_u(1), .rs1(5), .rd_ex(5),
                 .ex_en(1), .ex_mre(1)), 1, 0);
        direct_hzd("VF-F05-6", mk_txn(.br(1), .brt(1), .rs1_u(1), .rs1(5),
                 .rd_ex(5), .ex_en(1), .ex_mre(0)), 1, 0);
    endfunction

    function void direct_f06();
        direct_hzd("VF-F06-1", mk_txn(.rs1_u(1), .rs1(5), .rs2_u(1), .rs2(5),
                 .rd_ex(5), .ex_en(1), .ex_mre(1)), 1, 0);
        direct_hzd("VF-F06-2", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5), .ex_en(1),
                 .ex_mre(0), .rd_mem(5), .mem_en(1), .mem_mre(1), .br(1)), 1, 0);
        direct_hzd("VF-F06-3", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5), .ex_en(1),
                 .ex_mre(1), .rs2_u(1), .rs2(6), .rd_mem(6), .mem_en(1),
                 .mem_mre(1), .br(1)), 1, 0);
    endfunction

    function void direct_f07();
        direct_hzd("VF-F07-1", mk_txn(.rs1_u(1), .rs1(31), .rd_ex(31),
                 .ex_en(1), .ex_mre(1)), 1, 0);
        direct_hzd("VF-F07-2", mk_txn(.rs1_u(1), .rs1(5), .rd_ex(21),
                 .ex_en(1), .ex_mre(1)), 0, 0);
    endfunction

    // VF-R01: thanh ghi pipeline khi chạy, stall, flush. VF-RST: reset
    function void direct_regs();
        // load-use: rs1 = x5, load ở EX ghi x5
        //                                                                          rst pc_next     din      s  f  PC            ID EX MEM WB
        direct_reg("VF-RST-0_RESET",   mk_txn(),                                    0, 32'h1000, 4'b1111, 0, 0, 32'h0000_0000, 0, 0, 0, 0);
        direct_reg("VF-R00_SETUP",     mk_txn(),                                    1, 32'h1000, 4'b1111, 0, 0, 32'h0000_0000, 0, 0, 0, 0);
        direct_reg("VF-R01-1_STALL",   mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5), .ex_en(1), .ex_mre(1)),
                                                                                    1, 32'h3000, 4'b0100, 1, 0, 32'h0000_1000, 1, 1, 1, 1);
        // stall: PC, IF/ID giữ; ID/EX thành bubble; EX/MEM, MEM/WB vẫn đi tiếp
        direct_reg("VF-R01-2_FLUSH",   mk_txn(.jump(1)),                            1, 32'h2000, 4'b1111, 0, 1, 32'h0000_1000, 1, 0, 0, 0);
        // flush: IF/ID về 0, PC nhảy
        direct_reg("VF-R01-3_RUN",     mk_txn(),                                    1, 32'h3000, 4'b1111, 0, 0, 32'h0000_2000, 0, 1, 1, 1);
        direct_reg("VF-R01-4_CHECK",   mk_txn(),                                    1, 32'h4000, 4'b1111, 0, 0, 32'h0000_3000, 1, 1, 1, 1);
        // reset giữa lúc stall: mọi thanh ghi về 0 ngay
        direct_reg("VF-RST-1_MID",     mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5), .ex_en(1), .ex_mre(1)),
                                                                                    0, 32'h5000, 4'b1111, 1, 0, 32'h0000_0000, 0, 0, 0, 0);
        direct_reg("VF-RST-2_STALL",   mk_txn(.rs1_u(1), .rs1(5), .rd_ex(5), .ex_en(1), .ex_mre(1)),
                                                                                    1, 32'h5000, 4'b1111, 1, 0, 32'h0000_0000, 0, 0, 0, 0);
        direct_reg("VF-RST-3_CHECK",   mk_txn(),                                    1, 32'h0000, 4'b0000, 0, 0, 32'h0000_0000, 0, 0, 1, 1);
    endfunction

    function void build_direct_tests();
        direct_f01();
        direct_f02();
        direct_f03();
        direct_f04();
        direct_f05();
        direct_f06();
        direct_f07();
        direct_regs();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     HA_PIPE FINAL REPORT");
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
