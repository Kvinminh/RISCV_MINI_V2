class br_jump_sb;

    br_jump_ref     ref_m;
    mailbox #(br_jump_txn) mon2sb;     // cái DUT thật sự nhận và trả ra
    mailbox #(br_jump_txn) gen2sb;     // cái generator muốn gửi, kèm KQ viết tay
    int                num_txn;    // env gán = generator.total()

    int   direct_pass, direct_fail;
    int   random_pass, random_fail;
    int   fail;                    // tổng số txn sai
    event done;

    function new(mailbox #(br_jump_txn) mon2sb,
                 mailbox #(br_jump_txn) gen2sb);
        this.mon2sb = mon2sb;
        this.gen2sb = gen2sb;
        ref_m = new();
    endfunction

    // In ra đúng những field bị lệch
    function void show_diff(br_jump_out_t a, br_jump_out_t b, string na, string nb);
        if (a.compare_a !== b.compare_a)
            $display("    compare_a: %s=%0h %s=%0h", na, a.compare_a, nb, b.compare_a);
        if (a.compare_b !== b.compare_b)
            $display("    compare_b: %s=%0h %s=%0h", na, a.compare_b, nb, b.compare_b);
        if (a.br_taken !== b.br_taken)
            $display("    br_taken: %s=%0h %s=%0h", na, a.br_taken, nb, b.br_taken);
        if (a.addr_a !== b.addr_a)
            $display("    addr_a: %s=%0h %s=%0h", na, a.addr_a, nb, b.addr_a);
        if (a.addr_b !== b.addr_b)
            $display("    addr_b: %s=%0h %s=%0h", na, a.addr_b, nb, b.addr_b);
        if (a.pc_jump !== b.pc_jump)
            $display("    pc_jump: %s=%0h %s=%0h", na, a.pc_jump, nb, b.pc_jump);
    endfunction

    // So 1 txn, trả về 1 nếu đúng hết
    function bit check(br_jump_txn act, br_jump_txn gen);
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
        br_jump_txn act, gen;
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
