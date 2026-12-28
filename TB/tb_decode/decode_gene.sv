class decode_gene;

    // Kịch bản random
    typedef enum int {
        SC_RAND,      // 9 opcode bất kỳ
        SC_LOAD,      // load, đủ các funct3 (extension)
        SC_JUMP,      // JAL / JALR / BRANCH
        SC_INVALID    // opcode không hợp lệ, không được bật gì
    } sc_e;

    mailbox #(decode_txn) gen2drv;    // sang driver
    mailbox #(decode_txn) gen2sb;     // bản sao sang scoreboard (mang theo KQ viết tay)

    decode_txn direct_q[$];           // txn viết tay, test nạp vào
    decode_txn plan[$];               // direct + random, dựng trong build()
    int     num_txn;               // số txn random
    event   done;

    function new(mailbox #(decode_txn) gen2drv,
                 mailbox #(decode_txn) gen2sb,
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
    function void add_direct(decode_txn t);
        direct_q.push_back(t);
    endfunction

    function sc_e pick_sc();
        int r;
        r = $urandom_range(0, 99);
        if      (r < 45) return SC_RAND;
        else if (r < 65) return SC_LOAD;
        else if (r < 80) return SC_JUMP;
        else             return SC_INVALID;
    endfunction

    function bit gen_one(sc_e sc, decode_txn t);
        bit ok;
        case (sc)
            SC_LOAD: ok = (t.randomize() with { ins[6:0] == OPCODE_LOAD;
                            ins[14:12] inside {3'b000, 3'b001, 3'b010, 3'b100, 3'b101}; }) == 1;
            SC_JUMP: ok = (t.randomize() with {
                            ins[6:0] inside {OPCODE_JAL, OPCODE_JALR, OPCODE_BRANCH}; }) == 1;
            SC_INVALID: begin
                t.c_opcode.constraint_mode(0);
                ok = (t.randomize() with {
                    !(ins[6:0] inside {OPCODE_LOAD, OPCODE_STORE, OPCODE_BRANCH, OPCODE_JAL, OPCODE_JALR,
                                       OPCODE_OP_IMM, OPCODE_OP, OPCODE_LUI, OPCODE_AUIPC}); }) == 1;
            end
            default: ok = (t.randomize() == 1);
        endcase
        return ok;
    endfunction

    // Dựng toàn bộ txn trước khi chạy: direct trước, random sau
    function void build();
        decode_txn t;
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
