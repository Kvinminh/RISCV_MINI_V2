class decode_test;

    decode_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual decode_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    function void direct_apply(string name, logic [31:0] ins, decode_out_t expected);
        decode_txn t = new();
        t.name       = name;
        t.ins        = ins;
        t.has_direct = 1;
        t.direct     = expected;
        env.agents.generator.add_direct(t);
    endfunction

    function decode_out_t e_default();
        decode_out_t e;
        e = '0;
        e.deco.wb_ctrl.sel_wb = ALU_MEM;   // mặc định thiết kế, không thuộc spec
        return e;
    endfunction

    function decode_out_t e_op();                // R-type
        decode_out_t e = e_default();
        e.deco.ex_ctrl.alu_op = ALU_RTYPE;
        e.deco.wb_ctrl.reg_en = 1'b1;
        e.rs1_used = 1'b1;
        e.rs2_used = 1'b1;
        return e;
    endfunction

    function decode_out_t e_opimm();             // I-type ALU
        decode_out_t e = e_default();
        e.deco.ex_ctrl.alu_op = ALU_ITYPE;
        e.deco.ex_ctrl.sel_b  = IMM_EX;
        e.deco.wb_ctrl.reg_en = 1'b1;
        e.rs1_used = 1'b1;
        return e;
    endfunction

    function decode_out_t e_load();              // LW: funct3[2]=0 nên extension = 1
        decode_out_t e = e_default();
        e.deco.ex_ctrl.sel_b    = IMM_EX;
        e.deco.mem_ctrl.dmem_re = 1'b1;
        e.deco.extension        = 1'b1;
        e.deco.wb_ctrl.reg_en   = 1'b1;
        e.deco.wb_ctrl.sel_wb   = MEM_RDATA;
        e.rs1_used = 1'b1;
        return e;
    endfunction

    function decode_out_t e_store();
        decode_out_t e = e_default();
        e.deco.imm_sel = IMMGEN_S;
        e.deco.ex_ctrl.sel_b     = IMM_EX;
        e.deco.mem_ctrl.dmem_wri = 1'b1;
        e.rs1_used = 1'b1;
        e.rs2_used = 1'b1;
        return e;
    endfunction

    function decode_out_t e_branch();
        decode_out_t e = e_default();
        e.deco.imm_sel = IMMGEN_B;
        e.deco.br_en = 1'b1;
        e.rs1_used   = 1'b1;
        e.rs2_used   = 1'b1;
        return e;
    endfunction

    function decode_out_t e_jal();
        decode_out_t e = e_default();
        e.deco.imm_sel = IMMGEN_J;
        e.deco.jal_en         = 1'b1;
        e.deco.ex_ctrl.sel_a  = PC_CUR_EX;
        e.deco.ex_ctrl.sel_b  = IMM_EX;
        e.deco.wb_ctrl.reg_en = 1'b1;
        e.deco.wb_ctrl.sel_wb = PC4_MEM;
        e.jump_en = 1'b1;
        return e;
    endfunction

    function decode_out_t e_jalr();
        decode_out_t e = e_default();
        e.deco.ex_ctrl.sel_b  = IMM_EX;
        e.deco.jalr_en        = 1'b1;
        e.deco.wb_ctrl.reg_en = 1'b1;
        e.deco.wb_ctrl.sel_wb = PC4_MEM;
        e.rs1_used = 1'b1;
        e.jump_en  = 1'b1;
        return e;
    endfunction

    function decode_out_t e_lui();
        decode_out_t e = e_default();
        e.deco.imm_sel = IMMGEN_U;
        e.deco.ex_ctrl.sel_a  = ZERO_EX;
        e.deco.ex_ctrl.sel_b  = IMM_EX;
        e.deco.wb_ctrl.reg_en = 1'b1;
        return e;
    endfunction

    function decode_out_t e_auipc();
        decode_out_t e = e_default();
        e.deco.imm_sel = IMMGEN_U;
        e.deco.ex_ctrl.sel_a  = PC_CUR_EX;
        e.deco.ex_ctrl.sel_b  = IMM_EX;
        e.deco.wb_ctrl.reg_en = 1'b1;
        return e;
    endfunction

    // Opcode không thuộc 9 nhóm: không kích hoạt điều khiển nào
    function decode_out_t exp_by_opcode(logic [6:0] op);
        case (op)
            OPCODE_OP:     return e_op();
            OPCODE_OP_IMM: return e_opimm();
            OPCODE_LOAD:   return e_load();
            OPCODE_STORE:  return e_store();
            OPCODE_BRANCH: return e_branch();
            OPCODE_JAL:    return e_jal();
            OPCODE_JALR:   return e_jalr();
            OPCODE_LUI:    return e_lui();
            OPCODE_AUIPC:  return e_auipc();
            default:       return e_default();
        endcase
    endfunction

    // VR-F01: mỗi nhóm opcode một lệnh thật
    function void direct_basic();
        decode_out_t e;
        direct_apply("VR-F01-1_ADD",   32'h002081B3, e_op());
        direct_apply("VR-F01-2_ADDI",  32'h00508193, e_opimm());
        direct_apply("VR-F01-3_LW",    32'h0000A183, e_load());
        direct_apply("VR-F01-4_SW",    32'h0020A023, e_store());
        direct_apply("VR-F01-5_BEQ",   32'h00208463, e_branch());
        direct_apply("VR-F01-6_JAL",   32'h008000EF, e_jal());
        direct_apply("VR-F01-7_JALR",  32'h00008067, e_jalr());
        direct_apply("VR-F01-8_LUI",   32'h123451B7, e_lui());
        direct_apply("VR-F01-9_AUIPC", 32'h12345197, e_auipc());
        // VR-F01-10: LBU / LHU mở rộng số 0 nên extension = 0
        e = e_load();
        e.deco.extension = 1'b0;
        direct_apply("VR-F01-10_LBU",  32'h0000C183, e);
        direct_apply("VR-F01-10_LHU",  32'h0000D183, e);
        direct_apply("VR-F01-10_LB",   32'h00008183, e_load());
        direct_apply("VR-F01-10_LH",   32'h00009183, e_load());
    endfunction

    // VR-F02: quét đủ 128 giá trị ins[6:0]
    function void direct_opcode_sweep();
        logic [6:0] op;
        for (int n = 1; n <= 128; n++) begin
            op = 7'(n - 1);
            direct_apply($sformatf("VR-F02-%0d_op=%07b", n, op),
                         {7'd0, 5'd2, 5'd1, 3'b010, 5'd3, op}, exp_by_opcode(op));
        end
    endfunction

    function void build_direct_tests();
        direct_basic();
        direct_opcode_sweep();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     DECODE FINAL REPORT");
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
