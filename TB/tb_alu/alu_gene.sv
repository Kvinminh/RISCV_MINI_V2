class alu_gene;

    // Kịch bản random
    typedef enum int {
        SC_RAND,       // phép và toán hạng bất kỳ
        SC_CORNER,     // ADD/SUB với giá trị biên
        SC_LOGIC,      // AND/OR/XOR với pattern
        SC_SHIFT,      // SLL/SRL, shamt biên, B[31:5] có thể khác 0
        SC_WALKING     // A có đúng 1 bit = 1
    } sc_e;

    mailbox #(alu_txn) gen2drv;    // sang driver
    mailbox #(alu_txn) gen2sb;     // bản sao sang scoreboard (mang theo KQ viết tay)

    alu_txn direct_q[$];           // txn viết tay, test nạp vào
    alu_txn plan[$];               // direct + random, dựng trong build()
    int     num_txn;               // số txn random
    event   done;

    function new(mailbox #(alu_txn) gen2drv,
                 mailbox #(alu_txn) gen2sb,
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
    function void add_direct(alu_txn t);
        direct_q.push_back(t);
    endfunction

    function sc_e pick_sc();
        int r;
        r = $urandom_range(0, 99);
        if      (r < 20) return SC_RAND;
        else if (r < 45) return SC_CORNER;
        else if (r < 75) return SC_LOGIC;
        else if (r < 90) return SC_SHIFT;
        else             return SC_WALKING;
    endfunction

    function bit gen_one(sc_e sc, alu_txn t);
        bit ok;
        bit hi;
        case (sc)
            SC_CORNER: ok = (t.randomize() with {
                alu_ctrl inside {ALU_ADD, ALU_SUB};
                a_range  inside {ZERO, ONE, ALL_ONE, MAX_POS, MIN_NEG};
                b_range  inside {ZERO, ONE, ALL_ONE, MAX_POS, MIN_NEG};
            }) == 1;

            SC_LOGIC: ok = (t.randomize() with {
                alu_ctrl inside {ALU_AND, ALU_OR, ALU_XOR};
                a_range  inside {ZERO, ONE, ALL_ONE, PATTERN_A, PATTERN_5};
                b_range  inside {ZERO, ONE, ALL_ONE, PATTERN_A, PATTERN_5};
            }) == 1;

            SC_SHIFT: begin
                hi = 1'($urandom_range(0, 1));
                ok = (t.randomize() with {
                    alu_ctrl inside {ALU_SLL, ALU_SRL, ALU_SRA};
                    b_range == FULL;
                    B[4:0] inside {0, 1, 2, 15, 30, 31};
                    (B[31:5] != 0) == hi;
                }) == 1;
            end

            SC_WALKING: ok = (t.randomize() with {
                alu_ctrl inside {ALU_AND, ALU_OR, ALU_XOR, ALU_SLL, ALU_SRL};
                a_range == WALK_1;
            }) == 1;

            default: ok = (t.randomize() == 1);
        endcase
        return ok;
    endfunction

    // Quét đủ mọi tổ hợp của các cross, không phụ thuộc may rủi của seed
    function void add_sweep();
        alu_ctrl_e  op[8]  = '{ALU_ADD, ALU_SUB, ALU_AND, ALU_OR, ALU_XOR, ALU_SLL, ALU_SRL, ALU_SRA};
        range_e     ari[5] = '{ZERO, ONE, ALL_ONE, MAX_POS, MIN_NEG};
        range_e     lgc[5] = '{ZERO, ONE, ALL_ONE, PATTERN_A, PATTERN_5};
        bit [4:0]   sh[5]  = '{0, 1, 2, 15, 31};
        alu_ctrl_e  o;
        range_e     ra, rb;
        bit [4:0]   s;
        bit         h;
        alu_txn     t;
        bit         ok;

        foreach (op[i]) for (int j = 0; j < 5; j++) for (int k = 0; k < 5; k++) begin
            t = new();
            o = op[i];
            if (i < 5) begin
                ra = (i < 2) ? ari[j] : lgc[j];
                rb = (i < 2) ? ari[k] : lgc[k];
                ok = (t.randomize() with { alu_ctrl == o; a_range == ra; b_range == rb; }) == 1;
            end
            else begin
                s  = sh[j];
                h  = k[0];
                ok = (t.randomize() with { alu_ctrl == o; b_range == FULL; B[4:0] == s; (B[31:5] != 0) == h; }) == 1;
            end
            if (!ok) $fatal(1, "[GEN] sweep khong randomize duoc");
            t.name = $sformatf("SWEEP_%s_%0d_%0d", o.name(), j, k);
            plan.push_back(t);
        end
    endfunction

    // Dựng toàn bộ txn trước khi chạy: direct trước, random sau
    function void build();
        alu_txn t;
        sc_e    sc;

        plan.delete();
        foreach (direct_q[i]) plan.push_back(direct_q[i]);

        if (num_txn > 0) add_sweep();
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