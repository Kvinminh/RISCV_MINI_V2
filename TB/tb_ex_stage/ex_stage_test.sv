class ex_stage_test;

    ex_stage_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual ex_stage_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    localparam logic [31:0] RS1V = 32'h0000_0011;   // rs1_data (x1)
    localparam logic [31:0] RS2V = 32'h0000_0022;   // rs2_data (x2)
    localparam logic [31:0] PCV  = 32'h0000_1000;
    localparam logic [31:0] IMMV = 32'h0000_0005;
    localparam logic [31:0] MEMV = 32'h0000_00A0;   // kết quả ở MEM
    localparam logic [31:0] WBV  = 32'h0000_00B0;   // kết quả ở WB

    function id_ex_reg_t base_reg(sel_a_decode_e sa = RS1_EX, sel_b_decode_e sb = RS2_EX, int r1 = 1, int r2 = 2);
        id_ex_reg_t r;
        r = '0;
        r.ex_ctrl.alu_op = ALU_ADD_SUB;
        r.ex_ctrl.sel_a  = sa;
        r.ex_ctrl.sel_b  = sb;
        r.rs1_addr = riscv_reg_e'(r1);
        r.rs2_addr = riscv_reg_e'(r2);
        r.rd_addr  = riscv_reg_e'(3);
        r.rs1_data = RS1V;
        r.rs2_data = RS2V;
        r.pc_cur   = PCV;
        r.pc_4     = PCV + 4;
        r.imm_out  = IMMV;
        return r;
    endfunction

    // rd < 0: stage đó không ghi thanh ghi nào
    function for_info_t fi(int rd);
        for_info_t f;
        f = '0;
        if (rd >= 0) begin
            f.rd_addr = riscv_reg_e'(rd);
            f.reg_en  = 1;
        end
        return f;
    endfunction

    function void direct_apply(string name, id_ex_reg_t r, int rd_mem, int rd_wb, alu_ctrl_e e_op,
                               logic [31:0] e_A, logic [31:0] e_B, logic [31:0] e_alu, logic [31:0] e_rs2);
        ex_stage_txn t = new();
        t.name = name;
        t.reg_ex = r;
        t.for_info_mem = fi(rd_mem);
        t.for_info_wb  = fi(rd_wb);
        t.alu_mem = MEMV;
        t.alu_wb  = WBV;
        t.has_direct = 1;
        t.direct = '0;
        t.direct.alu_ctrl         = e_op;
        t.direct.A                = e_A;
        t.direct.B                = e_B;
        t.direct.ex_reg.alu       = e_alu;
        t.direct.ex_reg.rs2_data  = e_rs2;
        t.direct.ex_reg.f3        = r.f3;
        t.direct.ex_reg.pc_4      = PCV + 4;
        t.direct.ex_reg.rd_addr   = riscv_reg_e'(3);
        env.agents.generator.add_direct(t);
    endfunction

    // VF-F04: chọn toán hạng, không forward
    function void direct_f04();
        direct_apply("VF-F04-01_RS1_RS2",  base_reg(RS1_EX, RS2_EX),    -1, -1, ALU_ADD, 32'h11,   32'h22, 32'h33,   32'h22);
        direct_apply("VF-F04-02_RS1_IMM",  base_reg(RS1_EX, IMM_EX),    -1, -1, ALU_ADD, 32'h11,   32'h5,  32'h16,   32'h22);
        direct_apply("VF-F04-03_PC_RS2",   base_reg(PC_CUR_EX, RS2_EX), -1, -1, ALU_ADD, 32'h1000, 32'h22, 32'h1022, 32'h22);
        direct_apply("VF-F04-04_PC_IMM",   base_reg(PC_CUR_EX, IMM_EX), -1, -1, ALU_ADD, 32'h1000, 32'h5,  32'h1005, 32'h22);
        direct_apply("VF-F04-05_ZERO_RS2", base_reg(ZERO_EX, RS2_EX),   -1, -1, ALU_ADD, 32'h0,    32'h22, 32'h22,   32'h22);
        direct_apply("VF-F04-06_ZERO_IMM", base_reg(ZERO_EX, IMM_EX),   -1, -1, ALU_ADD, 32'h0,    32'h5,  32'h5,    32'h22);
    endfunction

    // VF-F05: forward
    function void direct_f05();
        direct_apply("VF-F05-01_A_MEM",    base_reg(),  1, -1, ALU_ADD, 32'hA0, 32'h22, 32'hC2,  32'h22);
        direct_apply("VF-F05-02_A_WB",     base_reg(), -1,  1, ALU_ADD, 32'hB0, 32'h22, 32'hD2,  32'h22);
        direct_apply("VF-F05-03_A_BOTH",   base_reg(),  1,  1, ALU_ADD, 32'hA0, 32'h22, 32'hC2,  32'h22);
        direct_apply("VF-F05-04_A_X0",     base_reg(RS1_EX, RS2_EX, 0, 2), 0, -1, ALU_ADD, 32'h11, 32'h22, 32'h33, 32'h22);
        direct_apply("VF-F05-05_B_MEM",    base_reg(),  2, -1, ALU_ADD, 32'h11, 32'hA0, 32'hB1,  32'hA0);
        direct_apply("VF-F05-06_B_WB",     base_reg(), -1,  2, ALU_ADD, 32'h11, 32'hB0, 32'hC1,  32'hB0);
        direct_apply("VF-F05-07_B_BOTH",   base_reg(),  2,  2, ALU_ADD, 32'h11, 32'hA0, 32'hB1,  32'hA0);
        direct_apply("VF-F05-08_B_X0",     base_reg(RS1_EX, RS2_EX, 1, 0), 0, -1, ALU_ADD, 32'h11, 32'h22, 32'h33, 32'h22);
        direct_apply("VF-F05-09_MEM_WB",   base_reg(),  1,  2, ALU_ADD, 32'hA0, 32'hB0, 32'h150, 32'hB0);
        direct_apply("VF-F05-10_WB_MEM",   base_reg(),  2,  1, ALU_ADD, 32'hB0, 32'hA0, 32'h150, 32'hA0);
        direct_apply("VF-F05-11_SAME_RS",  base_reg(RS1_EX, RS2_EX, 1, 1), 1, -1, ALU_ADD, 32'hA0, 32'hA0, 32'h140, 32'hA0);
        direct_apply("VF-F05-12_PC_FWD",   base_reg(PC_CUR_EX, RS2_EX), 1, -1, ALU_ADD, 32'h1000, 32'h22, 32'h1022, 32'h22);
        // Store: địa chỉ dùng imm nhưng dữ liệu rs2 vẫn phải forward
        direct_apply("VF-F05-14_ST_MEM",   base_reg(RS1_EX, IMM_EX),  2, -1, ALU_ADD, 32'h11, 32'h5, 32'h16, 32'hA0);
        direct_apply("VF-F05-16_ST_WB",    base_reg(RS1_EX, IMM_EX), -1,  2, ALU_ADD, 32'h11, 32'h5, 32'h16, 32'hB0);
        direct_apply("VF-F05-18_ST_BOTH",  base_reg(RS1_EX, IMM_EX),  1,  2, ALU_ADD, 32'hA0, 32'h5, 32'hA5, 32'hB0);
    endfunction

    // VF-F06: giải mã phép ALU, A = 0x11, B = 0x22 (R-type) hoặc 0x05 (I-type)
    function void direct_op(string name, alu_op_e op, bit f7_5, logic [2:0] f3, alu_ctrl_e e_op, logic [31:0] e_alu);
        id_ex_reg_t r;
        r = base_reg(RS1_EX, (op == ALU_ITYPE) ? IMM_EX : RS2_EX);
        r.ex_ctrl.alu_op = op;
        r.f7_5 = f7_5;
        r.f3   = f3_e'(f3);
        direct_apply(name, r, -1, -1, e_op, RS1V, (op == ALU_ITYPE) ? IMMV : RS2V, e_alu, RS2V);
    endfunction

    function void direct_f06();
        direct_op("VF-F06-01_ADD",   ALU_RTYPE, 0, 3'b000, ALU_ADD, 32'h0000_0033);
        direct_op("VF-F06-02_SUB",   ALU_RTYPE, 1, 3'b000, ALU_SUB, 32'hFFFF_FFEF);
        direct_op("VF-F06-03_SLL",   ALU_RTYPE, 0, 3'b001, ALU_SLL, 32'h0000_0044);    // 0x11 << 2
        direct_op("VF-F06-04_XOR",   ALU_RTYPE, 0, 3'b100, ALU_XOR, 32'h0000_0033);
        direct_op("VF-F06-05_SRL",   ALU_RTYPE, 0, 3'b101, ALU_SRL, 32'h0000_0004);    // 0x11 >> 2
        direct_op("VF-F06-06_OR",    ALU_RTYPE, 0, 3'b110, ALU_OR,  32'h0000_0033);
        direct_op("VF-F06-07_AND",   ALU_RTYPE, 0, 3'b111, ALU_AND, 32'h0000_0000);
        direct_op("VF-F06-08_ADDI",  ALU_ITYPE, 0, 3'b000, ALU_ADD, 32'h0000_0016);
        direct_op("VF-F06-09_ADDI_F7", ALU_ITYPE, 1, 3'b000, ALU_ADD, 32'h0000_0016);  // imm[10]=1 không thành SUB
        direct_op("VF-F06-10_SLLI",  ALU_ITYPE, 0, 3'b001, ALU_SLL, 32'h0000_0220);    // 0x11 << 5
        direct_op("VF-F06-11_XORI",  ALU_ITYPE, 0, 3'b100, ALU_XOR, 32'h0000_0014);
        direct_op("VF-F06-12_ORI",   ALU_ITYPE, 0, 3'b110, ALU_OR,  32'h0000_0015);
        direct_op("VF-F06-13_ANDI",  ALU_ITYPE, 0, 3'b111, ALU_AND, 32'h0000_0001);
        direct_op("VF-F06-14_ADDR",  ALU_ADD_SUB, 1, 3'b111, ALU_ADD, 32'h0000_0033);  // load/store: f3, f7 bị bỏ qua
        direct_op("VF-F06-15_SLT",   ALU_RTYPE, 0, 3'b010, ALU_SLT,  32'h1);           // 0x11 < 0x22
        direct_op("VF-F06-16_SLTU",  ALU_RTYPE, 0, 3'b011, ALU_SLTU, 32'h1);
        direct_op("VF-F06-17_SRA",   ALU_RTYPE, 1, 3'b101, ALU_SRA,  32'h4);           // 0x11 >>> 2
        direct_op("VF-F06-18_SLTI",  ALU_ITYPE, 0, 3'b010, ALU_SLT,  32'h0);           // 0x11 < 0x05 sai
        direct_op("VF-F06-19_SLTIU", ALU_ITYPE, 0, 3'b011, ALU_SLTU, 32'h0);
        direct_op("VF-F06-20_SRAI",  ALU_ITYPE, 1, 3'b101, ALU_SRA,  32'h0);           // 0x11 >>> 5
    endfunction

    function void build_direct_tests();
        direct_f04();
        direct_f05();
        direct_f06();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     EX_STAGE FINAL REPORT");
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
