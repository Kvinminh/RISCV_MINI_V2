class sram_uart_gene;

    // Kịch bản random
    typedef enum int {
        SC_WRITE,     // ghi SRAM
        SC_READ,      // đọc SRAM
        SC_UART,      // gửi hoặc đọc UART
        SC_OTHER      // thiết bị khác, SRAM không được đổi
    } sc_e;

    mailbox #(sram_uart_txn) gen2drv;    // sang driver
    mailbox #(sram_uart_txn) gen2sb;     // bản sao sang scoreboard (mang theo KQ viết tay)

    sram_uart_txn direct_q[$];           // txn viết tay, test nạp vào
    sram_uart_txn plan[$];               // direct + random, dựng trong build()
    int     num_txn;               // số txn random
    event   done;

    function new(mailbox #(sram_uart_txn) gen2drv,
                 mailbox #(sram_uart_txn) gen2sb,
                 int num_txn);
        this.gen2drv = gen2drv;
        this.gen2sb  = gen2sb;
        this.num_txn = num_txn;
    endfunction

    // Tổng số txn thật sự sẽ chạy
    function int total();
        return plan.size();
    endfunction

    // Test gọi hàm này để đưa 1 txn viết tay vào luồng chung
    function void add_direct(sram_uart_txn t);
        direct_q.push_back(t);
    endfunction

    function sc_e pick_sc();
        int r;
        r = $urandom_range(0, 99);
        if      (r < 40) return SC_WRITE;
        else if (r < 75) return SC_READ;
        else if (r < 90) return SC_UART;
        else             return SC_OTHER;
    endfunction

    function bit gen_one(sc_e sc, sram_uart_txn t);
        bit ok;
        case (sc)
            SC_WRITE: ok = (t.randomize() with { mem_wri == 1; dev_sel == DEV_SRAM; }) == 1;
            SC_READ:  ok = (t.randomize() with { mem_wri == 0; dev_sel == DEV_SRAM; }) == 1;
            SC_UART:  ok = (t.randomize() with { dev_sel == DEV_UART; }) == 1;
            SC_OTHER: ok = (t.randomize() with { dev_sel inside {DEV_GPIO, DEV_NONE}; }) == 1;
            default: ok = (t.randomize() == 1);
        endcase
        return ok;
    endfunction

    // Dựng toàn bộ txn trước khi chạy: direct trước, random sau
    function void build();
        sram_uart_txn t;
        sc_e    sc;

        plan.delete();
        foreach (direct_q[i]) plan.push_back(direct_q[i]);
        // SRAM không có reset: ghi đủ 16 word trước, để random không đọc chỗ chưa ghi
        for (int w = 0; w < 16 && num_txn > 0; w++) begin
            t = new();
            t.name     = $sformatf("INIT_%0d", w);
            t.addr     = (w < 14) ? 32'(w * 4) : 32'(32'hFC0 + w * 4);
            t.rs2_data = $urandom;
            t.mem_wri  = 1;
            t.mask     = 4'b1111;
            t.dev_sel  = DEV_SRAM;
            plan.push_back(t);
        end
        for (int k = 0; k < num_txn; k++) begin
            sc = pick_sc();
            t  = new();
            if (!gen_one(sc, t))
                $fatal(1, "[GEN] kich ban %s khong randomize duoc", sc.name());
            t.name = $sformatf("%s_%0d", sc.name(), k);
            plan.push_back(t);
        end
        $display("[GEN] direct=%0d random=%0d total=%0d",
                 direct_q.size(), num_txn, plan.size());
    endfunction

    // Direct hay random đều đi ra cùng một cửa này
    task run();
        foreach (plan[i]) begin
            gen2sb.put(plan[i].clone());
            gen2drv.put(plan[i]);
        end
        -> done;
    endtask
endclass
