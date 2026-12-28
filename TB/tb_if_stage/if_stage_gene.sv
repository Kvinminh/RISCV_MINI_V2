class if_stage_gene;

    // Kịch bản random
    typedef enum int {
        SC_RAND,      // bất kỳ
        SC_SEQ,       // không nhảy, PC + 4
        SC_JUMP,      // jal / jalr / branch taken
        SC_BR_NT,     // branch không taken
        SC_STALL      // stall, có hoặc không có lệnh nhảy
    } sc_e;

    mailbox #(if_stage_txn) gen2drv;    // sang driver
    mailbox #(if_stage_txn) gen2sb;     // bản sao sang scoreboard (mang theo KQ viết tay)

    if_stage_txn direct_q[$];           // txn viết tay, test nạp vào
    if_stage_txn plan[$];               // direct + random, dựng trong build()
    int     num_txn;               // số txn random
    event   done;

    function new(mailbox #(if_stage_txn) gen2drv,
                 mailbox #(if_stage_txn) gen2sb,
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
    function void add_direct(if_stage_txn t);
        direct_q.push_back(t);
    endfunction

    function sc_e pick_sc();
        int r;
        r = $urandom_range(0, 99);
        if      (r < 30) return SC_RAND;
        else if (r < 45) return SC_SEQ;
        else if (r < 80) return SC_JUMP;
        else if (r < 90) return SC_BR_NT;
        else             return SC_STALL;
    endfunction

    function bit gen_one(sc_e sc, if_stage_txn t);
        bit ok;
        case (sc)
            // Trình mô phỏng chốt nhánh dist trước khi giải, nên phải tắt dist khi kịch bản ép giá trị
            SC_SEQ: begin
                t.c_rst_n.constraint_mode(0); t.c_stall.constraint_mode(0);
                ok = (t.randomize() with { rst_n == 1; stall_pc == 0;
                      jump.jal == 0; jump.jalr == 0; jump.br_en == 0; }) == 1;
            end
            SC_JUMP: begin
                t.c_rst_n.constraint_mode(0); t.c_stall.constraint_mode(0);
                ok = (t.randomize() with { rst_n == 1; stall_pc == 0;
                      (jump.jal || jump.jalr || (jump.br_en && jump.br_taken)); }) == 1;
            end
            SC_BR_NT: begin
                t.c_rst_n.constraint_mode(0);
                ok = (t.randomize() with { rst_n == 1; jump.br_en == 1; jump.br_taken == 0; }) == 1;
            end
            SC_STALL: begin
                t.c_rst_n.constraint_mode(0); t.c_stall.constraint_mode(0);
                ok = (t.randomize() with { rst_n == 1; stall_pc == 1; }) == 1;
            end
            default: ok = (t.randomize() == 1);
        endcase
        return ok;
    endfunction

    // Dựng toàn bộ txn trước khi chạy: direct trước, random sau
    function void build();
        if_stage_txn t;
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
