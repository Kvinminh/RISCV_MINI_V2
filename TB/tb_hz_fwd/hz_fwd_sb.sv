class hz_fwd_sb;

    hz_fwd_ref     ref_m;
    mailbox #(hz_fwd_txn) mon2sb;     // cái DUT thật sự nhận và trả ra
    mailbox #(hz_fwd_txn) gen2sb;     // cái generator muốn gửi, kèm KQ viết tay
    int                num_txn;    // env gán = generator.total()

    int   direct_pass, direct_fail;
    int   random_pass, random_fail;
    int   fail;                    // tổng số txn sai
    event done;

    function new(mailbox #(hz_fwd_txn) mon2sb,
                 mailbox #(hz_fwd_txn) gen2sb);
        this.mon2sb = mon2sb;
        this.gen2sb = gen2sb;
        ref_m = new();
    endfunction

    // In ra đúng những field bị lệch
    function void show_diff(hz_fwd_out_t a, hz_fwd_out_t b, string na, string nb);
        if (a.hzd_ctrl !== b.hzd_ctrl)
            $display("    hzd_ctrl: %s=%0h %s=%0h", na, a.hzd_ctrl, nb, b.hzd_ctrl);
        if (a.for_id_a !== b.for_id_a)
            $display("    for_id_a: %s=%0h %s=%0h", na, a.for_id_a, nb, b.for_id_a);
        if (a.for_id_b !== b.for_id_b)
            $display("    for_id_b: %s=%0h %s=%0h", na, a.for_id_b, nb, b.for_id_b);
        if (a.for_ex_a !== b.for_ex_a)
            $display("    for_ex_a: %s=%0h %s=%0h", na, a.for_ex_a, nb, b.for_ex_a);
        if (a.for_ex_b !== b.for_ex_b)
            $display("    for_ex_b: %s=%0h %s=%0h", na, a.for_ex_b, nb, b.for_ex_b);
    endfunction

    // So 1 txn, trả về 1 nếu đúng hết
    function bit check(hz_fwd_txn act, hz_fwd_txn gen);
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
        hz_fwd_txn act, gen;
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
