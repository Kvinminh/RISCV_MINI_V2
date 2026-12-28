class id_stage_test;

    id_stage_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual id_stage_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    localparam logic [31:0] PCV  = 32'h0000_1000;
    localparam logic [31:0] X5   = 32'h0000_0011;     // giá trị ghi sẵn vào x5
    localparam logic [31:0] X6   = 32'h0000_0022;     // giá trị ghi sẵn vào x6
    localparam logic [31:0] EXV  = 32'hAAAA_0001;
    localparam logic [31:0] MEMV = 32'hBBBB_0002;
    localparam logic [31:0] WBV  = 32'hCCCC_0003;
    localparam logic [6:0]  OP_R = 7'h33, OP_I = 7'h13, OP_LD = 7'h03, OP_ST = 7'h23, OP_BR = 7'h63;
    localparam logic [6:0]  OP_JAL = 7'h6F, OP_JALR = 7'h67, OP_LUI = 7'h37, OP_AUIPC = 7'h17;

    function automatic logic [31:0] ins_r(input logic [6:0] f7, input logic [4:0] rs2,
                                          input logic [4:0] rs1, input logic [2:0] f3,
                                          input logic [4:0] rd,  input logic [6:0] op);
        return {f7, rs2, rs1, f3, rd, op};
    endfunction

    function automatic logic [31:0] ins_i(input logic [11:0] imm, input logic [4:0] rs1,
                                          input logic [2:0] f3,   input logic [4:0] rd,
                                          input logic [6:0] op);
        return {imm, rs1, f3, rd, op};
    endfunction

    function automatic logic [31:0] ins_s(input logic [11:0] imm, input logic [4:0] rs2,
                                          input logic [4:0] rs1, input logic [2:0] f3,
                                          input logic [6:0] op);
        return {imm[11:5], rs2, rs1, f3, imm[4:0], op};
    endfunction

    function automatic logic [31:0] ins_b(input logic [12:0] imm, input logic [4:0] rs2,
                                          input logic [4:0] rs1, input logic [2:0] f3,
                                          input logic [6:0] op);
        return {imm[12], imm[10:5], rs2, rs1, f3, imm[4:1], imm[11], op};
    endfunction

    function automatic logic [31:0] ins_u(input logic [31:0] imm, input logic [4:0] rd,
                                          input logic [6:0] op);
        return {imm[31:12], rd, op};
    endfunction

    function automatic logic [31:0] ins_j(input logic [20:0] imm, input logic [4:0] rd,
                                          input logic [6:0] op);
        return {imm[20], imm[10:1], imm[11], imm[19:12], rd, op};
    endfunction

    function for_info_t fi(int rd, bit en = 1, bit load = 0);
        for_info_t f;
        f.rd_addr = riscv_reg_e'(rd);
        f.reg_en  = en;
        f.mem_re  = load;
        return f;
    endfunction

    function id_stage_txn base(string name, logic [31:0] ins, logic [31:0] pc = PCV);
        id_stage_txn t = new();
        t.name = name;
        t.rst_n = 1;
        t.reg_id = {pc, pc + 32'd4, ins};
        t.wb = '0;
        t.for_info_ex = '0; t.for_info_mem = '0; t.for_info_wb = '0;
        t.alu_ex = EXV; t.alu_mem = MEMV; t.alu_wb = WBV;
        t.has_direct = 1; t.direct = '0; t.direct_mask = '0;
        return t;
    endfunction

    function void add(id_stage_txn t);
        env.agents.generator.add_direct(t);
    endfunction

    // Ghi regfile qua cổng WB trong lúc ID chạy NOP
    function void direct_write(string name, int rd, logic [31:0] data);
        id_stage_txn t = base(name, 32'h0000_0013);
        t.wb.reg_en = 1; t.wb.rd_addr = riscv_reg_e'(rd); t.wb.rd_data = data;
        add(t);
    endfunction

    // Đọc rs1 = r1, rs2 = r2, chờ đúng giá trị trong ID/EX
    function void direct_read(string name, int r1, int r2, logic [31:0] e1, logic [31:0] e2);
        id_stage_txn t = base(name, ins_r(7'h00, 5'(r2), 5'(r1), 3'b000, 5'd3, OP_R));
        t.direct.id_reg.rs1_data = e1; t.direct_mask.id_reg.rs1_data = '1;
        t.direct.id_reg.rs2_data = e2; t.direct_mask.id_reg.rs2_data = '1;
        add(t);
    endfunction

    // Giải mã: imm và loại nhảy
    function void direct_dec(string name, logic [31:0] ins, logic [31:0] e_imm, bit jal, bit jalr, bit br);
        id_stage_txn t = base(name, ins);
        t.direct.id_reg.imm_out = e_imm; t.direct_mask.id_reg.imm_out = '1;
        t.direct.jump.jal   = jal;       t.direct_mask.jump.jal   = 1;
        t.direct.jump.jalr  = jalr;      t.direct_mask.jump.jalr  = 1;
        t.direct.jump.br_en = br;        t.direct_mask.jump.br_en = 1;
        add(t);
    endfunction

    // Branch với hai toán hạng lấy từ MEM (x5) và WB (x6)
    function void direct_br(string name, logic [2:0] f3, logic [31:0] a, logic [31:0] b, bit e_taken);
        id_stage_txn t = base(name, ins_b(13'h0010, 5'd6, 5'd5, f3, OP_BR));
        t.for_info_mem = fi(5); t.alu_mem = a;
        t.for_info_wb  = fi(6); t.alu_wb  = b;
        t.direct.jump.br_taken        = e_taken;       t.direct_mask.jump.br_taken        = 1;
        t.direct.jump.pc_jump         = 32'h0000_1010; t.direct_mask.jump.pc_jump         = '1;
        t.direct.hzd_ctrl.flush_if_id = e_taken;       t.direct_mask.hzd_ctrl.flush_if_id = 1;
        t.direct_mask.hzd_ctrl.stall_pc = 1;           // phải = 0
        add(t);
    endfunction

    // Địa chỉ nhảy; fex/fmem/fwb = 1 nếu stage đó đang ghi x5
    function void direct_jump(string name, logic [31:0] ins, logic [31:0] pc, bit fex, bit fmem, bit fwb,
                              logic [31:0] src, logic [31:0] e_pc);
        id_stage_txn t = base(name, ins, pc);
        if (fex)  begin t.for_info_ex  = fi(5); t.alu_ex  = src; end
        if (fmem) begin t.for_info_mem = fi(5); t.alu_mem = src; end
        if (fwb)  begin t.for_info_wb  = fi(5); t.alu_wb  = src; end
        t.direct.jump.pc_jump = e_pc; t.direct_mask.jump.pc_jump = '1;
        add(t);
    endfunction

    // Hazard. s = stall, f = flush IF/ID
    function void direct_hzd(string name, logic [31:0] ins, for_info_t ex, for_info_t mem, bit s, bit f);
        id_stage_txn t = base(name, ins);
        t.for_info_ex = ex; t.for_info_mem = mem;
        t.direct.hzd_ctrl.stall_pc    = s;
        t.direct.hzd_ctrl.stall_if_id = s;
        t.direct.hzd_ctrl.flush_id_ex = s;
        t.direct.hzd_ctrl.flush_if_id = f;
        t.direct_mask.hzd_ctrl = '1;
        add(t);
    endfunction

    // VF-F00: regfile
    function void direct_f00();
        id_stage_txn t;
        direct_read ("VF-F00-01_RESET0",  5, 6, 32'h0, 32'h0);
        direct_write("VF-F00-02_WR_X5",   5, X5);
        direct_write("VF-F00-02_WR_X6",   6, X6);
        direct_read ("VF-F00-02_RD",      5, 6, X5, X6);
        direct_write("VF-F00-03_WR_X0",   0, 32'hFFFF_FFFF);
        direct_read ("VF-F00-03_RD_X0",   0, 6, 32'h0, X6);
        // Ghi x7 cùng chu kỳ với đọc x7: rs1_data phải là giá trị MỚI (regfile write-through)
        t = base("VF-F00-04_SAME_CYCLE", ins_r(7'h00, 5'd6, 5'd7, 3'b000, 5'd3, OP_R));
        t.wb.reg_en = 1; t.wb.rd_addr = riscv_reg_e'(7); t.wb.rd_data = 32'h77;
        t.for_info_wb = fi(7); t.alu_wb = 32'h77;
        t.direct.id_reg.rs1_data = 32'h77; t.direct_mask.id_reg.rs1_data = '1;
        add(t);
        direct_read ("VF-F00-04_NEXT",    7, 6, 32'h77, X6);
    endfunction

    // VF-F01: giải mã
    function void direct_f01();
        direct_dec("VF-F01-01_ADD",    ins_r(7'h00, 5'd2, 5'd1, 3'b000, 5'd3, OP_R), 32'h0000_0002, 0, 0, 0);
        direct_dec("VF-F01-02_SUB",    ins_r(7'h20, 5'd5, 5'd4, 3'b000, 5'd6, OP_R), 32'h0000_0405, 0, 0, 0);
        direct_dec("VF-F01-03_ADDI",   ins_i(12'hFFF, 5'd7, 3'b000, 5'd8, OP_I), 32'hFFFF_FFFF, 0, 0, 0);
        direct_dec("VF-F01-05_LH",     ins_i(12'h7FF, 5'd11, 3'b001, 5'd12, OP_LD), 32'h0000_07FF, 0, 0, 0);
        direct_dec("VF-F01-06_LBU",    ins_i(12'h800, 5'd11, 3'b100, 5'd13, OP_LD), 32'hFFFF_F800, 0, 0, 0);
        direct_dec("VF-F01-07_SW",     ins_s(12'hFF0, 5'd14, 5'd15, 3'b010, OP_ST), 32'hFFFF_FFF0, 0, 0, 0);
        direct_dec("VF-F01-08_BEQ",    ins_b(13'h1FFE, 5'd6, 5'd5, 3'b000, OP_BR), 32'hFFFF_FFFE, 0, 0, 1);
        direct_dec("VF-F01-09_BLTU",   ins_b(13'h0FFE, 5'd6, 5'd5, 3'b110, OP_BR), 32'h0000_0FFE, 0, 0, 1);
        direct_dec("VF-F01-10_JAL",    ins_j(21'h1FFFFE, 5'd1, OP_JAL), 32'hFFFF_FFFE, 1, 0, 0);
        direct_dec("VF-F01-11_JALR",   ins_i(12'h801, 5'd5, 3'b000, 5'd1, OP_JALR), 32'hFFFF_F801, 0, 1, 0);
        direct_dec("VF-F01-12_LUI",    ins_u(32'hFFFF_F000, 5'd13, OP_LUI), 32'hFFFF_F000, 0, 0, 0);
        direct_dec("VF-F01-13_AUIPC",  ins_u(32'h8000_0000, 5'd14, OP_AUIPC), 32'h8000_0000, 0, 0, 0);
    endfunction

    // VF-F03: branch
    function void direct_f03();
        direct_br("VF-F03-01_BEQ_eq",  3'b000, 32'h5, 32'h5, 1);
        direct_br("VF-F03-02_BEQ_ne",  3'b000, 32'h5, 32'h6, 0);
        direct_br("VF-F03-03_BNE_eq",  3'b001, 32'h5, 32'h5, 0);
        direct_br("VF-F03-04_BNE_ne",  3'b001, 32'h5, 32'h6, 1);
        direct_br("VF-F03-05_BLT",     3'b100, 32'h8000_0000, 32'h1, 1);
        direct_br("VF-F03-06_BLT",     3'b100, 32'h1, 32'h8000_0000, 0);
        direct_br("VF-F03-07_BGE",     3'b101, 32'h1, 32'h8000_0000, 1);
        direct_br("VF-F03-08_BGE",     3'b101, 32'h8000_0000, 32'h1, 0);
        direct_br("VF-F03-09_BLTU",    3'b110, 32'h8000_0000, 32'h1, 0);
        direct_br("VF-F03-10_BLTU",    3'b110, 32'h1, 32'h8000_0000, 1);
        direct_br("VF-F03-11_BGEU",    3'b111, 32'hFFFF_FFFF, 32'h0, 1);
        direct_br("VF-F03-12_BGEU",    3'b111, 32'h0, 32'hFFFF_FFFF, 0);
    endfunction

    // VF-F04, VF-F05: địa chỉ nhảy
    function void direct_f04_f05();
        logic [31:0] jalr4 = ins_i(12'h004, 5'd5, 3'b000, 5'd1, OP_JALR);
        direct_jump("VF-F04-01_JALR_RF",   jalr4, PCV, 0, 0, 0, 32'h0, 32'h0000_0014);   // (0x11 + 4) & ~1
        direct_jump("VF-F04-02_JALR_EX",   jalr4, PCV, 1, 0, 0, 32'h2000, 32'h0000_2004);
        direct_jump("VF-F04-03_JALR_MEM",  jalr4, PCV, 0, 1, 0, 32'h3000, 32'h0000_3004);
        direct_jump("VF-F04-04_JALR_WB",   jalr4, PCV, 0, 0, 1, 32'h4000, 32'h0000_4004);
        direct_jump("VF-F05-02_JAL_P4",    ins_j(21'h4, 5'd1, OP_JAL), PCV, 0, 0, 0, 32'h0, 32'h0000_1004);
        direct_jump("VF-F05-03_JAL_M4",    ins_j(21'h1FFFFC, 5'd1, OP_JAL), PCV, 0, 0, 0, 32'h0, 32'h0000_0FFC);
        direct_jump("VF-F05-05_BR_M4",     ins_b(13'h1FFC, 5'd6, 5'd5, 3'b000, OP_BR), PCV, 0, 0, 0, 32'h0, 32'h0000_0FFC);
        direct_jump("VF-F05-06_JALR_ODD",  ins_i(12'h000, 5'd5, 3'b000, 5'd1, OP_JALR), PCV, 0, 1, 0, 32'h1001, 32'h0000_1000);
        direct_jump("VF-F05-08_JALR_BIG",  ins_i(12'h7FF, 5'd5, 3'b000, 5'd1, OP_JALR), PCV, 0, 1, 0, 32'h8000_0000, 32'h8000_07FE);
    endfunction

    // VF-F06: hazard nhìn từ cả stage
    function void direct_f06();
        logic [31:0] add_5_6 = ins_r(7'h00, 5'd6, 5'd5, 3'b000, 5'd3, OP_R);
        logic [31:0] beq_5_6 = ins_b(13'h0010, 5'd6, 5'd5, 3'b000, OP_BR);
        logic [31:0] lui_x5  = ins_u(32'h0002_8000, 5'd3, OP_LUI);     // ins[19:15] = 5 nhưng LUI không đọc rs1
        direct_hzd("VF-F06-01_LOAD_USE",   add_5_6, fi(5, 1, 1), '0, 1, 0);
        direct_hzd("VF-F06-02_ALU_USE",    add_5_6, fi(5), '0, 0, 0);
        direct_hzd("VF-F06-03_BR_ALU_EX",  beq_5_6, fi(5), '0, 1, 0);
        direct_hzd("VF-F06-04_BR_LD_MEM",  beq_5_6, '0, fi(6, 1, 1), 1, 0);
        direct_hzd("VF-F06-05_LUI_NO_RS",  lui_x5,  fi(5, 1, 1), '0, 0, 0);
        direct_hzd("VF-F06-06_JAL_FLUSH",  ins_j(21'h4, 5'd1, OP_JAL), '0, '0, 0, 1);
    endfunction

    function void build_direct_tests();
        direct_f00();
        direct_f01();
        direct_f03();
        direct_f04_f05();
        direct_f06();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     ID_STAGE FINAL REPORT");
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
