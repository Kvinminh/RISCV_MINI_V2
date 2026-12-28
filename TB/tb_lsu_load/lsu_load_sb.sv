class lsu_load_sb;

    lsu_load_ref     ref_m;
    mailbox #(lsu_load_txn) mon2sb;     // cái DUT thật sự nhận và trả ra
    mailbox #(lsu_load_txn) gen2sb;     // cái generator muốn gửi, kèm KQ viết tay
    int                num_txn;    // env gán = generator.total()

    int   direct_pass, direct_fail;
    int   random_pass, random_fail;
    int   fail;                    // tổng số txn sai
    event done;

    function new(mailbox #(lsu_load_txn) mon2sb,
                 mailbox #(lsu_load_txn) gen2sb);
        this.mon2sb = mon2sb;
        this.gen2sb = gen2sb;
        ref_m = new();
    endfunction

    // In ra đúng những field bị lệch
    function void show_diff(lsu_load_out_t a, lsu_load_out_t b, string na, string nb);
        if (a.mask !== b.mask)
            $display("    mask: %s=%0h %s=%0h", na, a.mask, nb, b.mask);
        if (a.dev_sel !== b.dev_sel)
            $display("    dev_sel: %s=%0h %s=%0h", na, a.dev_sel, nb, b.dev_sel);
        if (a.rdata_raw !== b.rdata_raw)
            $display("    rdata_raw: %s=%0h %s=%0h", na, a.rdata_raw, nb, b.rdata_raw);
        if (a.mem_rdata !== b.mem_rdata)
            $display("    mem_rdata: %s=%0h %s=%0h", na, a.mem_rdata, nb, b.mem_rdata);
    endfunction

    // So 1 txn, trả về 1 nếu đúng hết
    function bit check(lsu_load_txn act, lsu_load_txn gen);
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
        lsu_load_txn act, gen;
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
