class immgen_gene;

    // Kịch bản random
    typedef enum int {
        SC_RAND,      // format và imm bất kỳ
        SC_NEG,       // imm âm
        SC_POS,       // imm dương
        SC_ONES,      // mọi bit imm = 1
        SC_ZERO       // mọi bit imm = 0
    } sc_e;

    mailbox #(immgen_txn) gen2drv;    // sang driver
    mailbox #(immgen_txn) gen2sb;     // bản sao sang scoreboard (mang theo KQ viết tay)

    immgen_txn direct_q[$];           // txn viết tay, test nạp vào
    immgen_txn plan[$];               // direct + random, dựng trong build()
    int     num_txn;               // số txn random
    event   done;

    function new(mailbox #(immgen_txn) gen2drv,
                 mailbox #(immgen_txn) gen2sb,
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
    function void add_direct(immgen_txn t);
        direct_q.push_back(t);
    endfunction

    function sc_e pick_sc();
        int r;
        r = $urandom_range(0, 99);
        if      (r < 50) return SC_RAND;
        else if (r < 65) return SC_NEG;
        else if (r < 80) return SC_POS;
        else if (r < 90) return SC_ONES;
        else             return SC_ZERO;
    endfunction

    function bit gen_one(sc_e sc, immgen_txn t);
        bit ok;
        case (sc)
            SC_NEG:  ok = (t.randomize() with { ins[31] == 1; }) == 1;
            SC_POS:  ok = (t.randomize() with { ins[31] == 0; }) == 1;
            SC_ONES: ok = (t.randomize() with { ins[31:7] == '1; }) == 1;
            SC_ZERO: ok = (t.randomize() with { ins[31:7] == '0; }) == 1;
            default: ok = (t.randomize() == 1);
        endcase
        return ok;
    endfunction

    // Dựng toàn bộ txn trước khi chạy: direct trước, random sau
    function void build();
        immgen_txn t;
        sc_e    sc;

        plan.delete();
        foreach (direct_q[i]) plan.push_back(direct_q[i]);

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
