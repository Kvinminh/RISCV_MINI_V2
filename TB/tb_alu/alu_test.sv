class alu_test;

    alu_env env;
    string  mode = "all";      // +TEST=direct | random | all

    function new(virtual alu_if vif, int num_txn);
        void'($value$plusargs("TEST=%s", mode));
        if (mode == "direct") num_txn = 0;
        env = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // DIRECT TEST
    // Chỉ TẠO txn rồi đưa vào generator, không đụng vào vif.
    // Sau đó txn đi chung luồng: gen -> drv -> DUT -> mon -> sb / cov
    //////////////////////////////////////////
    function void direct_apply(
        string       name,
        alu_ctrl_e   op,
        logic [31:0] a,
        logic [31:0] b,
        logic [31:0] expected
    );
        alu_txn t = new();
        t.name       = name;
        t.alu_ctrl   = op;
        t.A          = a;
        t.B          = b;
        t.has_direct = 1;
        t.direct_alu = expected;
        env.agents.generator.add_direct(t);
    endfunction

    function void direct_add_sub();
        // VR-F02-1 to VR-F02-6
        direct_apply("VR-F02-1", ALU_ADD,
                     32'h00000000, 32'h00000000, 32'h00000000);
        direct_apply("VR-F02-2", ALU_ADD,
                     32'h12345678, 32'h00000000, 32'h12345678);
        direct_apply("VR-F02-3", ALU_ADD,
                     32'h7FFFFFFF, 32'h00000001, 32'h80000000);
        direct_apply("VR-F02-4", ALU_ADD,
                     32'h55555555, 32'h55555555, 32'hAAAAAAAA);
        direct_apply("VR-F02-5", ALU_ADD,
                     32'hFFFFFFFF, 32'h00000001, 32'h00000000);
        direct_apply("VR-F02-6", ALU_ADD,
                     32'hFFFFFFFF, 32'hFFFFFFFF, 32'hFFFFFFFE);

        // VR-F02-7: ADD random

        // VR-F02-8 to VR-F02-13
        direct_apply("VR-F02-8", ALU_SUB,
                     32'h12345678, 32'h12345678, 32'h00000000);
        direct_apply("VR-F02-9", ALU_SUB,
                     32'h12345678, 32'h00000000, 32'h12345678);
        direct_apply("VR-F02-10", ALU_SUB,
                     32'h80000000, 32'h00000001, 32'h7FFFFFFF);
        direct_apply("VR-F02-11", ALU_SUB,
                     32'h00000000, 32'h00000001, 32'hFFFFFFFF);
        direct_apply("VR-F02-12", ALU_SUB,
                     32'h00000000, 32'hFFFFFFFF, 32'h00000001);
        direct_apply("VR-F02-13", ALU_SUB,
                     32'h00000001, 32'h00000002, 32'hFFFFFFFF);

        // VR-F02-14: SUB random

    endfunction

    function void direct_logic();
        // VR-F02-15 to VR-F02-25
        direct_apply("VR-F02-15", ALU_AND,
                     32'h12345678, 32'h00000000, 32'h00000000);
        direct_apply("VR-F02-16", ALU_AND,
                     32'h12345678, 32'hFFFFFFFF, 32'h12345678);
        direct_apply("VR-F02-17", ALU_AND,
                     32'hAAAAAAAA, 32'h55555555, 32'h00000000);
        direct_apply("VR-F02-18", ALU_AND,
                     32'h12345678, 32'h12345678, 32'h12345678);

        direct_apply("VR-F02-19", ALU_OR,
                     32'h12345678, 32'h00000000, 32'h12345678);
        direct_apply("VR-F02-20", ALU_OR,
                     32'h12345678, 32'hFFFFFFFF, 32'hFFFFFFFF);
        direct_apply("VR-F02-21", ALU_OR,
                     32'hAAAAAAAA, 32'h55555555, 32'hFFFFFFFF);

        direct_apply("VR-F02-22", ALU_XOR,
                     32'h12345678, 32'h12345678, 32'h00000000);
        direct_apply("VR-F02-23", ALU_XOR,
                     32'h12345678, 32'h00000000, 32'h12345678);
        direct_apply("VR-F02-24", ALU_XOR,
                     32'h12345678, 32'hFFFFFFFF, 32'hEDCBA987);
        direct_apply("VR-F02-25", ALU_XOR,
                     32'hAAAAAAAA, 32'h55555555, 32'hFFFFFFFF);
    endfunction

    function void direct_shift();
        // VR-F02-26 to VR-F02-37
        direct_apply("VR-F02-26", ALU_SLL,
                     32'h12345678, 32'd0, 32'h12345678);
        direct_apply("VR-F02-27", ALU_SLL,
                     32'h00000001, 32'd1, 32'h00000002);
        direct_apply("VR-F02-28", ALU_SLL,
                     32'hFFFFFFFF, 32'd2, 32'hFFFFFFFC);
        direct_apply("VR-F02-29", ALU_SLL,
                     32'h00000001, 32'd31, 32'h80000000);
        direct_apply("VR-F02-30", ALU_SLL,
                     32'h12345678, 32'd32, 32'h12345678);
        direct_apply("VR-F02-31", ALU_SLL,
                     32'h00000001, 32'hFFFFFFE2, 32'h00000004);

        direct_apply("VR-F02-32", ALU_SRL,
                     32'h12345678, 32'd0, 32'h12345678);
        direct_apply("VR-F02-33", ALU_SRL,
                     32'h80000000, 32'd1, 32'h40000000);
        direct_apply("VR-F02-34", ALU_SRL,
                     32'hFFFFFFFF, 32'd2, 32'h3FFFFFFF);
        direct_apply("VR-F02-35", ALU_SRL,
                     32'hFFFFFFFF, 32'd31, 32'h00000001);
        direct_apply("VR-F02-36", ALU_SRL,
                     32'h80000000, 32'd32, 32'h80000000);
        direct_apply("VR-F02-37", ALU_SRL,
                     32'h80000000, 32'hFFFFFFE2, 32'h20000000);
    endfunction

    function void direct_walking_one();
        logic [31:0] a, b, expected;

        // VR-F02-38
        for (int i = 0; i < 32; i++) begin
            a = 32'h00000001 << i;
            b = $urandom;

            direct_apply($sformatf("VR-F02-38_AND_%0d", i),
                         ALU_AND, a, b, a & b);

            direct_apply($sformatf("VR-F02-38_OR_%0d", i),
                         ALU_OR, a, b, a | b);

            direct_apply($sformatf("VR-F02-38_XOR_%0d", i),
                         ALU_XOR, a, b, a ^ b);

            expected = a << b[4:0];
            direct_apply($sformatf("VR-F02-38_SLL_%0d", i),
                         ALU_SLL, a, b, expected);

            expected = a >> b[4:0];
            direct_apply($sformatf("VR-F02-38_SRL_%0d", i),
                         ALU_SRL, a, b, expected);
        end
    endfunction

    function void direct_default();
        logic [31:0] a, b;

        a = 32'hA5A55A5A;
        b = 32'h5A5AA5A5;

        // VR-F02-39
        direct_apply("VR-F02-39_INVALID", alu_ctrl_e'('1),
                     a, b, 32'h00000000);
    endfunction

    // VR-F02-40..42: so sánh và dịch số học, KQ viết tay
    function void direct_slt_sra();
        direct_apply("VR-F02-40_SLT_NEG_POS",   ALU_SLT,  32'hFFFF_FFFF, 32'h0000_0001, 32'd1);
        direct_apply("VR-F02-40_SLT_POS_NEG",   ALU_SLT,  32'h0000_0001, 32'hFFFF_FFFF, 32'd0);
        direct_apply("VR-F02-40_SLT_MIN_MAX",   ALU_SLT,  32'h8000_0000, 32'h7FFF_FFFF, 32'd1);
        direct_apply("VR-F02-40_SLT_MAX_MIN",   ALU_SLT,  32'h7FFF_FFFF, 32'h8000_0000, 32'd0);
        direct_apply("VR-F02-40_SLT_EQ",        ALU_SLT,  32'h8000_0000, 32'h8000_0000, 32'd0);
        direct_apply("VR-F02-41_SLTU_BIG_1",    ALU_SLTU, 32'hFFFF_FFFF, 32'h0000_0001, 32'd0);
        direct_apply("VR-F02-41_SLTU_1_BIG",    ALU_SLTU, 32'h0000_0001, 32'hFFFF_FFFF, 32'd1);
        direct_apply("VR-F02-41_SLTU_0_1",      ALU_SLTU, 32'h0000_0000, 32'h0000_0001, 32'd1);
        direct_apply("VR-F02-41_SLTU_EQ",       ALU_SLTU, 32'hFFFF_FFFF, 32'hFFFF_FFFF, 32'd0);
        direct_apply("VR-F02-42_SRA_NEG",       ALU_SRA,  32'h8000_0000, 32'd4,         32'hF800_0000);
        direct_apply("VR-F02-42_SRA_POS",       ALU_SRA,  32'h7FFF_FFFF, 32'd4,         32'h07FF_FFFF);
        direct_apply("VR-F02-42_SRA_0",         ALU_SRA,  32'h8000_0001, 32'd0,         32'h8000_0001);
        direct_apply("VR-F02-42_SRA_31",        ALU_SRA,  32'h8000_0000, 32'd31,        32'hFFFF_FFFF);
        direct_apply("VR-F02-42_SRA_MASK",      ALU_SRA,  32'h8000_0000, 32'h0000_0021, 32'hC000_0000);
    endfunction

    function void build_direct_tests();
        direct_add_sub();
        direct_logic();
        direct_shift();
        direct_walking_one();
        direct_slt_sra();
        direct_default();
    endfunction

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////
    function void report();
        $display("============================================================");
        $display("                     ALU FINAL REPORT");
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