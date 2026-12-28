class br_jump_gene;

    // Kịch bản random
    typedef enum int {
        SC_RAND,      // bất kỳ
        SC_BRANCH,    // branch, toán hạng biên
        SC_BR_EQ,     // branch, hai toán hạng bằng nhau
        SC_JALR,      // JALR, mọi nguồn rs1
        SC_PC_REL     // JAL / branch, đích tính từ PC
    } sc_e;

    mailbox #(br_jump_txn) gen2drv;    // sang driver
    mailbox #(br_jump_txn) gen2sb;     // bản sao sang scoreboard (mang theo KQ viết tay)

    br_jump_txn direct_q[$];           // txn viết tay, test nạp vào
    br_jump_txn plan[$];               // direct + random, dựng trong build()
    int     num_txn;               // số txn random
    event   done;

    function new(mailbox #(br_jump_txn) gen2drv,
                 mailbox #(br_jump_txn) gen2sb,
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
    function void add_direct(br_jump_txn t);
        direct_q.push_back(t);
    endfunction

    function sc_e pick_sc();
        int r;
        r = $urandom_range(0, 99);
        if      (r < 20) return SC_RAND;
        else if (r < 50) return SC_BRANCH;
        else if (r < 70) return SC_BR_EQ;
        else if (r < 90) return SC_JALR;
        else             return SC_PC_REL;
    endfunction

    function bit gen_one(sc_e sc, br_jump_txn t);
        bit ok;
        case (sc)
            SC_BRANCH: ok = (t.randomize() with { br_en == 1; }) == 1;
            SC_BR_EQ: begin
                t.c_data.constraint_mode(0);        // mọi nguồn cùng một giá trị nên không dùng dist
                ok = (t.randomize() with { br_en == 1; rs1_data == rs2_data; rs1_data == alu_ex;
                      rs1_data == alu_mem; rs1_data == alu_wb; }) == 1;
            end
            SC_JALR:   ok = (t.randomize() with { jalr == 1; }) == 1;
            SC_PC_REL: ok = (t.randomize() with { jalr == 0; }) == 1;
            default: ok = (t.randomize() == 1);
        endcase
        return ok;
    endfunction

    // Dựng toàn bộ txn trước khi chạy: direct trước, random sau
    function void build();
        br_jump_txn t;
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
