class ha_pipe_sb;

    ha_pipe_ref     ref_m;
    mailbox #(ha_pipe_txn) mon2sb;     // cái DUT thật sự nhận và trả ra
    mailbox #(ha_pipe_txn) gen2sb;     // cái generator muốn gửi, kèm KQ viết tay
    int                num_txn;    // env gán = generator.total()

    int   direct_pass, direct_fail;
    int   random_pass, random_fail;
    int   fail;                    // tổng số txn sai
    event done;

    function new(mailbox #(ha_pipe_txn) mon2sb,
                 mailbox #(ha_pipe_txn) gen2sb);
        this.mon2sb = mon2sb;
        this.gen2sb = gen2sb;
        ref_m = new();
    endfunction

    // In ra đúng những field bị lệch
    function void show_diff(ha_pipe_out_t a, ha_pipe_out_t b, string na, string nb);
        if (a.hzd_ctrl !== b.hzd_ctrl)
            $display("    hzd_ctrl: %s=%0h %s=%0h", na, a.hzd_ctrl, nb, b.hzd_ctrl);
        if (a.pc_cur !== b.pc_cur)
            $display("    pc_cur: %s=%0h %s=%0h", na, a.pc_cur, nb, b.pc_cur);
        if (a.reg_id !== b.reg_id)
            $display("    reg_id: %s=%0h %s=%0h", na, a.reg_id, nb, b.reg_id);
        if (a.reg_ex !== b.reg_ex)
            $display("    reg_ex: %s=%0h %s=%0h", na, a.reg_ex, nb, b.reg_ex);
        if (a.reg_mem !== b.reg_mem)
            $display("    reg_mem: %s=%0h %s=%0h", na, a.reg_mem, nb, b.reg_mem);
        if (a.reg_wb !== b.reg_wb)
            $display("    reg_wb: %s=%0h %s=%0h", na, a.reg_wb, nb, b.reg_wb);
    endfunction

    // So 1 txn, trả về 1 nếu đúng hết
    function bit check(ha_pipe_txn act, ha_pipe_txn gen);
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
        ha_pipe_txn act, gen;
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
