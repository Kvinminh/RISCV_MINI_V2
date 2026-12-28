class decode_sb;

    decode_ref     ref_m;
    mailbox #(decode_txn) mon2sb;     // cái DUT thật sự nhận và trả ra
    mailbox #(decode_txn) gen2sb;     // cái generator muốn gửi, kèm KQ viết tay
    int                num_txn;    // env gán = generator.total()

    int   direct_pass, direct_fail;
    int   random_pass, random_fail;
    int   fail;                    // tổng số txn sai
    event done;

    function new(mailbox #(decode_txn) mon2sb,
                 mailbox #(decode_txn) gen2sb);
        this.mon2sb = mon2sb;
        this.gen2sb = gen2sb;
        ref_m = new();
    endfunction

    // In ra đúng những field bị lệch
    function void show_diff(decode_out_t a, decode_out_t b, string na, string nb);
        if (a.deco !== b.deco)
            $display("    deco: %s=%0h %s=%0h", na, a.deco, nb, b.deco);
        if (a.rs1_used !== b.rs1_used)
            $display("    rs1_used: %s=%0h %s=%0h", na, a.rs1_used, nb, b.rs1_used);
        if (a.rs2_used !== b.rs2_used)
            $display("    rs2_used: %s=%0h %s=%0h", na, a.rs2_used, nb, b.rs2_used);
        if (a.jump_en !== b.jump_en)
            $display("    jump_en: %s=%0h %s=%0h", na, a.jump_en, nb, b.jump_en);
    endfunction

    // So 1 txn, trả về 1 nếu đúng hết
    function bit check(decode_txn act, decode_txn gen);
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
        decode_txn act, gen;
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
