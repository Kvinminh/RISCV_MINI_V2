class hz_fwd_gene;

    // Kịch bản random
    typedef enum int {
        SC_RAND,      // bất kỳ
        SC_LOAD_USE,  // lệnh ở ID cần dữ liệu load ở EX
        SC_DEP_EX,    // branch/jump cần kết quả ở EX
        SC_DEP_MEM,   // phụ thuộc MEM
        SC_DEP_BOTH,  // rs1 = rs2 = rd
        SC_FWD        // rs trùng rd của ít nhất một stage, bật ghi
    } sc_e;

    mailbox #(hz_fwd_txn) gen2drv;    // sang driver
    mailbox #(hz_fwd_txn) gen2sb;     // bản sao sang scoreboard (mang theo KQ viết tay)

    hz_fwd_txn direct_q[$];           // txn viết tay, test nạp vào
    hz_fwd_txn plan[$];               // direct + random, dựng trong build()
    int     num_txn;               // số txn random
    event   done;

    function new(mailbox #(hz_fwd_txn) gen2drv,
                 mailbox #(hz_fwd_txn) gen2sb,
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
    function void add_direct(hz_fwd_txn t);
        direct_q.push_back(t);
    endfunction

    function sc_e pick_sc();
        int r;
        r = $urandom_range(0, 99);
        if      (r < 10) return SC_RAND;
        else if (r < 25) return SC_LOAD_USE;
        else if (r < 40) return SC_DEP_EX;
        else if (r < 60) return SC_DEP_MEM;
        else if (r < 80) return SC_DEP_BOTH;
        else             return SC_FWD;
    endfunction

    function bit gen_one(sc_e sc, hz_fwd_txn t);
        bit ok;
        case (sc)
            SC_LOAD_USE: ok = (t.randomize() with {  for_info_ex.reg_en == 1; for_info_ex.mem_re == 1;
                               rs1_used == 1; rs1_addr != 0; rs1_addr == for_info_ex.rd_addr; }) == 1;
            SC_DEP_EX:   ok = (t.randomize() with {  for_info_ex.reg_en == 1; (jump_en || br_en);
                               rs2_used == 1; rs2_addr != 0; rs2_addr == for_info_ex.rd_addr; }) == 1;
            SC_DEP_MEM:  ok = (t.randomize() with {  for_info_mem.reg_en == 1;
                               ((rs1_used && rs1_addr == for_info_mem.rd_addr) ||
                                (rs2_used && rs2_addr == for_info_mem.rd_addr));
                               for_info_mem.rd_addr != 0; }) == 1;
            SC_DEP_BOTH: ok = (t.randomize() with {  rs1_addr == rs2_addr; rs1_used == 1; rs2_used == 1; rs1_addr != 0;
                               (rs1_addr == for_info_ex.rd_addr || rs1_addr == for_info_mem.rd_addr);
                               for_info_ex.reg_en == 1; for_info_mem.reg_en == 1; }) == 1;
            SC_FWD:      ok = (t.randomize() with { for_info_ex.rd_addr inside {1, 2}; for_info_mem.rd_addr inside {1, 2};
                               for_info_wb.rd_addr inside {1, 2}; rs1_addr inside {1, 2}; rs2_addr inside {1, 2}; }) == 1;
            default: ok = (t.randomize() == 1);
        endcase
        return ok;
    endfunction

    // Quét đủ: loại lệnh ở ID x phụ thuộc rs1/rs2 x alu/load x stage EX/MEM
    function void add_sweep();
        hz_fwd_txn t;
        bit [1:0] ctl, dep;
        bit       ld, mem;
        bit       ok;
        for (int k = 0; k < 64; k++) begin
            {mem, ld, dep, ctl} = 6'(k);
            t  = new();
            ok = (t.randomize() with {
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
        hz_fwd_txn t;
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
