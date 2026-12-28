class ex_stage_gene;

    // Kịch bản random
    typedef enum int {
        SC_RAND,      // bất kỳ
        SC_RTYPE,     // R-type: rs1, rs2
        SC_ITYPE,     // I-type: rs1, imm
        SC_ADDR,      // load/store/LUI/AUIPC: ALU chỉ cộng
        SC_FWD        // bật ghi ở cả MEM và WB
    } sc_e;

    mailbox #(ex_stage_txn) gen2drv;    // sang driver
    mailbox #(ex_stage_txn) gen2sb;     // bản sao sang scoreboard (mang theo KQ viết tay)

    ex_stage_txn direct_q[$];           // txn viết tay, test nạp vào
    ex_stage_txn plan[$];               // direct + random, dựng trong build()
    int     num_txn;               // số txn random
    event   done;

    function new(mailbox #(ex_stage_txn) gen2drv,
                 mailbox #(ex_stage_txn) gen2sb,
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
    function void add_direct(ex_stage_txn t);
        direct_q.push_back(t);
    endfunction

    function sc_e pick_sc();
        int r;
        r = $urandom_range(0, 99);
        if      (r < 20) return SC_RAND;
        else if (r < 50) return SC_RTYPE;
        else if (r < 70) return SC_ITYPE;
        else if (r < 85) return SC_ADDR;
        else             return SC_FWD;
    endfunction

    function bit gen_one(sc_e sc, ex_stage_txn t);
        bit ok;
        case (sc)
            SC_RTYPE: ok = (t.randomize() with { reg_ex.ex_ctrl.alu_op == ALU_RTYPE;
                            reg_ex.ex_ctrl.sel_a == RS1_EX; reg_ex.ex_ctrl.sel_b == RS2_EX; }) == 1;
            SC_ITYPE: ok = (t.randomize() with { reg_ex.ex_ctrl.alu_op == ALU_ITYPE;
                            reg_ex.ex_ctrl.sel_a == RS1_EX; reg_ex.ex_ctrl.sel_b == IMM_EX; }) == 1;
            SC_ADDR:  ok = (t.randomize() with { reg_ex.ex_ctrl.alu_op == ALU_ADD_SUB;
                            reg_ex.ex_ctrl.sel_b == IMM_EX; }) == 1;
            SC_FWD:   ok = (t.randomize() with { for_info_mem.reg_en == 1; for_info_wb.reg_en == 1;
                            reg_ex.rs1_addr != 0; reg_ex.rs2_addr != 0; }) == 1;
            default: ok = (t.randomize() == 1);
        endcase
        return ok;
    endfunction

    // Dựng toàn bộ txn trước khi chạy: direct trước, random sau
    function void build();
        ex_stage_txn t;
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
