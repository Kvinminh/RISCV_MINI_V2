class immgen_test;

    immgen_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual immgen_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    function void direct_apply(string name, immgen_sel_e sel, logic [31:0] ins, logic [31:0] expected);
        immgen_txn t = new();
        t.name       = name;
        t.imm_sel    = sel;
        t.ins        = ins;
        t.has_direct = 1;
        t.direct     = expected;
        env.agents.generator.add_direct(t);
    endfunction

    // Ghép imm thành lệnh đúng format RISC-V. Encoder viết độc lập với cách
    // tách bit của DUT/ref nên direct test không tự kiểm chính mình.
    // rs1/rs2/rd/funct3 cố định, chỉ imm thay đổi.

    function automatic logic [31:0] enc_i(input logic [31:0] imm);
        return {imm[11:0], 5'd1, 3'b000, 5'd5, 7'b0010011};
    endfunction

    function automatic logic [31:0] enc_s(input logic [31:0] imm);
        return {imm[11:5], 5'd2, 5'd1, 3'b010, imm[4:0], 7'b0100011};
    endfunction

    function automatic logic [31:0] enc_b(input logic [31:0] imm);
        return {imm[12], imm[10:5], 5'd2, 5'd1, 3'b000, imm[4:1], imm[11], 7'b1100011};
    endfunction

    function automatic logic [31:0] enc_u(input logic [31:0] imm);
        return {imm[31:12], 5'd5, 7'b0110111};
    endfunction

    function automatic logic [31:0] enc_j(input logic [31:0] imm);
        return {imm[20], imm[10:1], imm[11], imm[19:12], 5'd5, 7'b1101111};
    endfunction

    function automatic logic [31:0] encode(immgen_sel_e sel, logic [31:0] imm);
        case (sel)
            IMMGEN_I: return enc_i(imm);
            IMMGEN_S: return enc_s(imm);
            IMMGEN_B: return enc_b(imm);
            IMMGEN_U: return enc_u(imm);
            IMMGEN_J: return enc_j(imm);
            default:  return '0;
        endcase
    endfunction

    // Encode imm theo format sel, rồi chờ output = expected
    function void direct_imm(string name, immgen_sel_e sel, logic [31:0] imm, logic [31:0] expected);
        direct_apply(name, sel, encode(sel, imm), expected);
    endfunction

    // I: imm[11:0], sign-extend từ bit 11
    function void direct_i_type();
        direct_imm("VR-I-01", IMMGEN_I, 32'h0000_0000, 32'h0000_0000); // zero
        direct_imm("VR-I-02", IMMGEN_I, 32'h0000_0001, 32'h0000_0001); // +1
        direct_imm("VR-I-03", IMMGEN_I, 32'hFFFF_FFFF, 32'hFFFF_FFFF); // -1
        direct_imm("VR-I-04", IMMGEN_I, 32'h0000_07FF, 32'h0000_07FF); // max dương
        direct_imm("VR-I-05", IMMGEN_I, 32'hFFFF_F800, 32'hFFFF_F800); // min âm

        for (int k = 0; k <= 10; k++)
            direct_imm($sformatf("VR-I-W%0d", k), IMMGEN_I,
                       32'h1 << k, 32'h1 << k);
    endfunction

    // S: imm[11:5] từ ins[31:25], imm[4:0] từ ins[11:7]
    function void direct_s_type();
        direct_imm("VR-S-01", IMMGEN_S, 32'h0000_0000, 32'h0000_0000);
        direct_imm("VR-S-02", IMMGEN_S, 32'h0000_0001, 32'h0000_0001);
        direct_imm("VR-S-03", IMMGEN_S, 32'hFFFF_FFFF, 32'hFFFF_FFFF);
        direct_imm("VR-S-04", IMMGEN_S, 32'h0000_07FF, 32'h0000_07FF);
        direct_imm("VR-S-05", IMMGEN_S, 32'hFFFF_F800, 32'hFFFF_F800);

        for (int k = 0; k <= 10; k++)
            direct_imm($sformatf("VR-S-W%0d", k), IMMGEN_S,
                       32'h1 << k, 32'h1 << k);
    endfunction

    // B: imm[12|10:5|4:1|11], bit 0 = 0
    function void direct_b_type();
        direct_imm("VR-B-01", IMMGEN_B, 32'h0000_0000, 32'h0000_0000); // zero
        direct_imm("VR-B-02", IMMGEN_B, 32'h0000_0002, 32'h0000_0002); // +2
        direct_imm("VR-B-03", IMMGEN_B, 32'hFFFF_FFFE, 32'hFFFF_FFFE); // -2
        direct_imm("VR-B-04", IMMGEN_B, 32'h0000_0FFE, 32'h0000_0FFE); // max dương
        direct_imm("VR-B-05", IMMGEN_B, 32'hFFFF_F000, 32'hFFFF_F000); // min âm

        for (int k = 1; k <= 11; k++)
            direct_imm($sformatf("VR-B-W%0d", k), IMMGEN_B,
                       32'h1 << k, 32'h1 << k);
    endfunction

    // U: imm[31:12], 12 bit thấp = 0
    function void direct_u_type();
        direct_imm("VR-U-01", IMMGEN_U, 32'h0000_0000, 32'h0000_0000);
        direct_imm("VR-U-02", IMMGEN_U, 32'h7FFF_F000, 32'h7FFF_F000); // max dương
        direct_imm("VR-U-03", IMMGEN_U, 32'h8000_0000, 32'h8000_0000); // min âm
        direct_imm("VR-U-04", IMMGEN_U, 32'hFFFF_F000, 32'hFFFF_F000); // -4096
        direct_imm("VR-U-05", IMMGEN_U, 32'h1234_5000, 32'h1234_5000);

        for (int k = 12; k <= 31; k++)
            direct_imm($sformatf("VR-U-W%0d", k), IMMGEN_U,
                       32'h1 << k, 32'h1 << k);
    endfunction

    // J: imm[20|10:1|11|19:12], bit 0 = 0
    function void direct_j_type();
        direct_imm("VR-J-01", IMMGEN_J, 32'h0000_0000, 32'h0000_0000);
        direct_imm("VR-J-02", IMMGEN_J, 32'h0000_0002, 32'h0000_0002); // +2
        direct_imm("VR-J-03", IMMGEN_J, 32'hFFFF_FFFE, 32'hFFFF_FFFE); // -2
        direct_imm("VR-J-04", IMMGEN_J, 32'h000F_FFFE, 32'h000F_FFFE); // max dương
        direct_imm("VR-J-05", IMMGEN_J, 32'hFFF0_0000, 32'hFFF0_0000); // min âm

        for (int k = 1; k <= 19; k++)
            direct_imm($sformatf("VR-J-W%0d", k), IMMGEN_J,
                       32'h1 << k, 32'h1 << k);
    endfunction

    // Sel ngoài enum: imm_out phải = 0
    function void direct_default();
        direct_apply("VR-DEF-01", immgen_sel_e'(4'hF), 32'hFFFF_FFFF, 32'h0000_0000);
        direct_apply("VR-DEF-02", immgen_sel_e'(4'h5), 32'hFFFF_FFFF, 32'h0000_0000);
    endfunction

    function void build_direct_tests();
        direct_i_type();
        direct_s_type();
        direct_b_type();
        direct_u_type();
        direct_j_type();
        direct_default();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     IMMGEN FINAL REPORT");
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
