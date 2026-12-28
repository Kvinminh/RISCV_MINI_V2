class ha_pipe_gene;

    // Kịch bản random
    typedef enum int {
        SC_RAND,      // bất kỳ
        SC_LOAD_USE,  // lệnh ở ID cần dữ liệu load ở EX
        SC_DEP_EX,    // branch/jump cần kết quả ở EX
        SC_DEP_MEM,   // phụ thuộc MEM
        SC_DEP_BOTH,  // rs1 = rs2 = rd
        SC_FLOW       // không hazard, pipeline chạy đều
    } sc_e;

    mailbox #(ha_pipe_txn) gen2drv;    // sang driver
    mailbox #(ha_pipe_txn) gen2sb;     // bản sao sang scoreboard (mang theo KQ viết tay)

    ha_pipe_txn direct_q[$];           // txn viết tay, test nạp vào
    ha_pipe_txn plan[$];               // direct + random, dựng trong build()
    int     num_txn;               // số txn random
    event   done;

    function new(mailbox #(ha_pipe_txn) gen2drv,
                 mailbox #(ha_pipe_txn) gen2sb,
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
    function void add_direct(ha_pipe_txn t);
        direct_q.push_back(t);
    endfunction

    function sc_e pick_sc();
        int r;
        r = $urandom_range(0, 99);
        if      (r < 20) return SC_RAND;
        else if (r < 35) return SC_LOAD_USE;
        else if (r < 50) return SC_DEP_EX;
        else if (r < 70) return SC_DEP_MEM;
        else if (r < 90) return SC_DEP_BOTH;
        else             return SC_FLOW;
    endfunction

    function bit gen_one(sc_e sc, ha_pipe_txn t);
        bit ok;
        case (sc)
            SC_LOAD_USE: ok = (t.randomize() with { rst_n == 1; for_info_ex.reg_en == 1; for_info_ex.mem_re == 1;
                               rs1_used == 1; rs1_addr != 0; rs1_addr == for_info_ex.rd_addr; }) == 1;
            SC_DEP_EX:   ok = (t.randomize() with { rst_n == 1; for_info_ex.reg_en == 1; (jump_en || br_en);
                               rs2_used == 1; rs2_addr != 0; rs2_addr == for_info_ex.rd_addr; }) == 1;
            SC_DEP_MEM:  ok = (t.randomize() with { rst_n == 1; for_info_mem.reg_en == 1;
                               ((rs1_used && rs1_addr == for_info_mem.rd_addr) ||
                                (rs2_used && rs2_addr == for_info_mem.rd_addr));
                               for_info_mem.rd_addr != 0; }) == 1;
            SC_DEP_BOTH: ok = (t.randomize() with { rst_n == 1; rs1_addr == rs2_addr; rs1_used == 1; rs2_used == 1; rs1_addr != 0;
                               (rs1_addr == for_info_ex.rd_addr || rs1_addr == for_info_mem.rd_addr);
                               for_info_ex.reg_en == 1; for_info_mem.reg_en == 1; }) == 1;
            SC_FLOW:     ok = (t.randomize() with { rst_n == 1; rs1_used == 0; rs2_used == 0; }) == 1;
            default: ok = (t.randomize() == 1);
        endcase
        return ok;
    endfunction

    // Quét đủ: loại lệnh ở ID x phụ thuộc rs1/rs2 x alu/load x stage EX/MEM
    function void add_sweep();
        ha_pipe_txn t;
        bit [1:0] ctl, dep;
        bit       ld, mem;
        bit       ok;
        for (int k = 0; k < 64; k++) begin
            {mem, ld, dep, ctl} = 6'(k);
            t  = new();
            ok = (t.randomize() with { rst_n == 1;
                jump_en == (ctl == 1); br_en == ctl[1]; ctl[1] -> br_taken == ctl[0];
                rs1_used == dep[0]; rs2_used == dep[1]; rs1_addr != 0; rs1_addr == rs2_addr;
                mem  -> (for_info_mem.reg_en == 1 && for_info_mem.mem_re == ld && for_info_mem.rd_addr == rs1_addr);
                !mem -> (for_info_ex.reg_en  == 1 && for_info_ex.mem_re  == ld && for_info_ex.rd_addr  == rs1_addr);
            }) == 1;
            if (!ok) $fatal(1, "[GEN] sweep %0d khong randomize duoc", k);
            t.name = $sformatf("SWEEP_%0d", k);
            plan.push_back(t);
        end
    endfunction

    // Dựng toàn bộ txn trước khi chạy: direct trước, random sau
    function void build();
        ha_pipe_txn t;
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
