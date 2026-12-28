class id_stage_sb;

    id_stage_ref     ref_m;
    mailbox #(id_stage_txn) mon2sb;     // cái DUT thật sự nhận và trả ra
    mailbox #(id_stage_txn) gen2sb;     // cái generator muốn gửi, kèm KQ viết tay
    int                num_txn;    // env gán = generator.total()

    int   direct_pass, direct_fail;
    int   random_pass, random_fail;
    int   fail;                    // tổng số txn sai
    event done;

    function new(mailbox #(id_stage_txn) mon2sb,
                 mailbox #(id_stage_txn) gen2sb);
        this.mon2sb = mon2sb;
        this.gen2sb = gen2sb;
        ref_m = new();
    endfunction

    // In ra đúng những field bị lệch
    function void show_diff(id_stage_out_t a, id_stage_out_t b, string na, string nb);
        if (a.jump !== b.jump)
            $display("    jump: %s=%0h %s=%0h", na, a.jump, nb, b.jump);
        if (a.hzd_ctrl !== b.hzd_ctrl)
            $display("    hzd_ctrl: %s=%0h %s=%0h", na, a.hzd_ctrl, nb, b.hzd_ctrl);
        if (a.id_reg !== b.id_reg)
            $display("    id_reg: %s=%0h %s=%0h", na, a.id_reg, nb, b.id_reg);
    endfunction

    // So 1 txn, trả về 1 nếu đúng hết
    function bit check(id_stage_txn act, id_stage_txn gen);
        bit ok = 1;

        // 1. Input tới DUT có đúng cái generator gửi không (bắt lỗi drv/mon)
        if (!act.same_in(gen)) begin
            ok = 0;
            $error("[SB][FAIL] %s\n  DUT nhan sai input: %s",
                   gen.cover2string(), act.cover2string());
        end

        // 2. DUT so với ref model
        ref_m.predict(act);
        if (act.out !== act.expected) begin
            ok = 0;
            $error("[SB][FAIL] %s", gen.cover2string());
            show_diff(act.out, act.expected, "DUT", "REF");
        end

        // 3. Direct: ref model so với KQ viết tay (bắt lỗi của chính ref)
        if (gen.has_direct &&
            (act.expected & gen.direct_mask) !== (gen.direct & gen.direct_mask)) begin
            ok = 0;
            $error("[SB][FAIL] %s", gen.cover2string());
            show_diff(act.expected & gen.direct_mask,
                      gen.direct & gen.direct_mask, "REF", "KQ_VIET_TAY");
        end
        return ok;
    endfunction

    task run();
        id_stage_txn act, gen;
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
