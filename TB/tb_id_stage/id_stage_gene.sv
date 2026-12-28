class id_stage_gene;

    // Kịch bản random
    typedef enum int {
        SC_RAND,      // lệnh bất kỳ
        SC_BRANCH,    // branch, mọi nguồn forward
        SC_BR_EQ,     // branch, hai toán hạng hay bằng nhau
        SC_JALR,      // JALR, mọi nguồn rs1
        SC_LOAD_USE   // load ở EX, lệnh ở ID cần ngay
    } sc_e;

    mailbox #(id_stage_txn) gen2drv;    // sang driver
    mailbox #(id_stage_txn) gen2sb;     // bản sao sang scoreboard (mang theo KQ viết tay)

    id_stage_txn direct_q[$];           // txn viết tay, test nạp vào
    id_stage_txn plan[$];               // direct + random, dựng trong build()
    int     num_txn;               // số txn random
    event   done;

    function new(mailbox #(id_stage_txn) gen2drv,
                 mailbox #(id_stage_txn) gen2sb,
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
    function void add_direct(id_stage_txn t);
        direct_q.push_back(t);
    endfunction

    function sc_e pick_sc();
        int r;
        r = $urandom_range(0, 99);
        if      (r < 30) return SC_RAND;
        else if (r < 55) return SC_BRANCH;
        else if (r < 70) return SC_BR_EQ;
        else if (r < 85) return SC_JALR;
        else             return SC_LOAD_USE;
    endfunction

    function bit gen_one(sc_e sc, id_stage_txn t);
        bit ok;
        case (sc)
            SC_BRANCH:   ok = (t.randomize() with { op == OPCODE_BRANCH; }) == 1;
            SC_BR_EQ:    ok = (t.randomize() with { op == OPCODE_BRANCH; r1 == r2; }) == 1;
            SC_JALR:     ok = (t.randomize() with { op == OPCODE_JALR; r1 != 0; }) == 1;
            SC_LOAD_USE: ok = (t.randomize() with { for_info_ex.mem_re == 1; for_info_ex.reg_en == 1;
                               r1 != 0; for_info_ex.rd_addr == r1; }) == 1;
            default: ok = (t.randomize() == 1);
        endcase
        return ok;
    endfunction

    // Dựng toàn bộ txn trước khi chạy: direct trước, random sau
    function void build();
        id_stage_txn t;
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
