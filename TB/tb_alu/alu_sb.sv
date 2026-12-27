class alu_sb;

    alu_ref     ref_m;
    mailbox #(alu_txn) mon2sb;     // cái DUT thật sự nhận và trả ra
    mailbox #(alu_txn) gen2sb;     // cái generator muốn gửi, kèm KQ viết tay
    int                num_txn;    // env gán = generator.total()

    int   direct_pass, direct_fail;
    int   random_pass, random_fail;
    int   fail;                    // tổng số txn sai
    event done;

    function new(mailbox #(alu_txn) mon2sb,
                 mailbox #(alu_txn) gen2sb);
        this.mon2sb = mon2sb;
        this.gen2sb = gen2sb;
        ref_m = new();
        ref_m.co_slt_sra = 0;      // RTL chưa làm SLT/SLTU/SRA
    endfunction

    // So 1 txn, trả về 1 nếu đúng hết
    function bit check(alu_txn act, alu_txn gen);
        bit ok = 1;

        // 1. Input tới DUT có đúng cái generator gửi không (bắt lỗi drv/mon)
        if ({act.alu_ctrl, act.A, act.B} !== {gen.alu_ctrl, gen.A, gen.B}) begin
            ok = 0;
            $error("[SB][FAIL] %s\n  DUT nhan sai input: ctrl=%0d A=%08h B=%08h",
                   gen.cover2string(), act.alu_ctrl, act.A, act.B);
        end

        // 2. DUT so với ref model
        ref_m.predict(act);
        if (act.alu !== act.expected_alu) begin
            ok = 0;
            $error("[SB][FAIL] %s\n  DUT=%08h  REF=%08h",
                   gen.cover2string(), act.alu, act.expected_alu);
        end

        // 3. Direct: ref model so với KQ viết tay (bắt lỗi của chính ref)
        if (gen.has_direct && act.expected_alu !== gen.direct_alu) begin
            ok = 0;
            $error("[SB][FAIL] %s\n  REF=%08h  KQ_VIET_TAY=%08h",
                   gen.cover2string(), act.expected_alu, gen.direct_alu);
        end
        return ok;
    endfunction

    task run();
        alu_txn act, gen;
        bit     ok;
        repeat (num_txn) begin
            mon2sb.get(act);
            gen2sb.get(gen);
            ok = check(act, gen);

            if (gen.has_direct) begin
                if (ok) direct_pass++; else direct_fail++;
            end
            else begin
                if (ok) random_pass++; else random_fail++;
            end
            if (!ok) fail++;
        end
        -> done;
    endtask

    function void report();
        $display("[SB] DIRECT PASS=%0d FAIL=%0d", direct_pass, direct_fail);
        $display("[SB] RANDOM PASS=%0d FAIL=%0d", random_pass, random_fail);
        $display("[SB] RESULT=%s", (fail == 0) ? "PASS" : "FAIL");
    endfunction
endclass