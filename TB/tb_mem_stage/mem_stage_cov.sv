



    //  viết cov khối lsu
    // f3 full case
    // alu  dc 4 case
  

    // khối addr deco
    // alu_result_i[31:28]) đủ h0 và h4
    // alu_result_i[15:12] có h0 và h1
    // có cả mem_re, memwwri



    // khối read_data
    // dev_sel có sram và uart
    


    // khối load 
    // phải đủa extension 
    // data_raw phải đủ biên và random 
    // 


    // khối store
    // 
    // 
    // mem_wri đủ 0 và 1 
    // mask đủ 
    // dev_sel đủ 
    // sram_wdataa gồm case biên và random 


    // function load
    // đủ mark, đủ dev( uart, sram,none), đủ extension
    

    //fucntino store
    // mark, dev_sel, đủ các case của alu

    










    

class mem_stage_cov;
    mailbox #(mem_stage_txn) mon2cov;

    int  sample_cnt = 0;
    real goal = 90.0;

    // ---------- Loại thao tác bộ nhớ ----------
    localparam int OP_NONE = 0;
    localparam int OP_LD   = 1;
    localparam int OP_ST   = 2;

    // ---------- Special case hit counters ----------
    int hit_sram   = 0;   // dev_sel = SRAM
    int hit_uart   = 0;   // dev_sel = UART
    int hit_none   = 0;   // dev_sel = NONE
    int hit_ld     = 0;
    int hit_st     = 0;
    int hit_sext   = 0;   // extension = 1
    int hit_zext   = 0;   // extension = 0
    int hit_neg    = 0;   // bit dấu của dữ liệu load = 1
    int hit_pos    = 0;   // bit dấu của dữ liệu load = 0

    // ---------- Helper ----------
    // Lấy loại thao tác. Chỉnh path nếu dmem_re/dmem_wri nằm ở chỗ khác (constraint đang dùng mem_strl).
    function automatic int get_op(mem_stage_txn t);
        if (t.reg_mem.mem_ctrl.dmem_re)  return OP_LD;
        if (t.reg_mem.mem_ctrl.dmem_wri) return OP_ST;
        return OP_NONE;
    endfunction

    // Bit dấu theo kích thước load: LB/LBU -> bit7, LH/LHU -> bit15, LW -> bit31
    function automatic bit sign_of(mem_stage_txn t);
        case (t.reg_mem.f3[1:0])
            2'b00:   return t.mem_rdata_raw[7];
            2'b01:   return t.mem_rdata_raw[15];
            default: return t.mem_rdata_raw[31];
        endcase
    endfunction

    // =====================================================================
    // 1. LSU control: f3 hợp lệ theo từng op (LD / ST)
    // =====================================================================
    covergroup cg_lsu_ctrl with function sample (mem_stage_txn t, int op);
        option.per_instance = 1;

        cp_op: coverpoint op {
            bins ld     = {OP_LD};
            bins st     = {OP_ST};
            ignore_bins none_op = {OP_NONE};
        }

        // LOAD hợp lệ: LB, LH, LW, LBU, LHU
        cp_ld_f3: coverpoint t.reg_mem.f3 iff (op == OP_LD) {
            bins lb  = {F3_000};
            bins lh  = {F3_001};
            bins lw  = {F3_010};
            bins lbu = {F3_100};
            bins lhu = {F3_101};
        }

        // STORE hợp lệ: SB, SH, SW
        cp_st_f3: coverpoint t.reg_mem.f3 iff (op == OP_ST) {
            bins sb = {F3_000};
            bins sh = {F3_001};
            bins sw = {F3_010};
        }
    endgroup

    // =====================================================================
    // 2. Address decode: alu[31:28] có h0, h4; alu[15:12] có h0, h1; có cả ld/st
    // =====================================================================
    covergroup cg_addr_dec with function sample (mem_stage_txn t, int op);
        option.per_instance = 1;

        cp_hi: coverpoint t.reg_mem.alu[31:28] {
            bins h0    = {4'h0};
            bins h4    = {4'h4};
            bins other = default;
        }
        cp_lo: coverpoint t.reg_mem.alu[15:12] {
            bins h0    = {4'h0};
            bins h1    = {4'h1};
            bins other = default;
        }
        cp_op: coverpoint op {
            bins ld = {OP_LD};
            bins st = {OP_ST};
        }

        cx_hi_lo: cross cp_hi, cp_lo;   // 4 case chính: (h0,h0) (h0,h1) (h4,h0) (h4,h1)
        cx_hi_op: cross cp_hi, cp_op;
        cx_lo_op: cross cp_lo, cp_op;
    endgroup

    // =====================================================================
    // 3. Read data: dev_sel có SRAM và UART (và NONE)
    // =====================================================================
    covergroup cg_read_dev with function sample (mem_stage_txn t, int op);
        option.per_instance = 1;

        cp_dev: coverpoint t.dev_sel {
            bins sram = {DEV_SRAM};
            bins uart = {DEV_UART};
            bins none = {DEV_NONE};
        }
        cp_op: coverpoint op {
            bins ld = {OP_LD};
            bins st = {OP_ST};
        }
        cx_dev_op: cross cp_dev, cp_op;
    endgroup

    // =====================================================================
    // 4. Giá trị dữ liệu: rdata (load) và wdata (store) phải có biên + random
    // =====================================================================
    covergroup cg_data_val with function sample (logic [31:0] v, bit is_rd);
        option.per_instance = 1;

        cp_rdata: coverpoint v iff (is_rd) {
            bins c[] = {32'h0000_0000, 32'h0000_0001, 32'h0000_007F, 32'h0000_0080,
                        32'h0000_00FF, 32'h0000_7FFF, 32'h0000_8000, 32'h0000_FFFF,
                        32'h7FFF_FFFF, 32'h8000_0000, 32'h8000_0001, 32'hFFFF_FFFE,
                        32'hFFFF_FFFF, 32'hFFFF_8000, 32'hFFFF_FF80, 32'h5555_5555};
            bins r0_zero   = {32'h0000_0000};
            bins r1_low16  = {[32'h0000_0001 : 32'h0000_FFFF]};
            bins r2_pos_hi = {[32'h0001_0000 : 32'h7FFF_FFFF]};
            bins r3_neg_lo = {[32'h8000_0000 : 32'hFFFE_FFFF]};
            bins r4_top16  = {[32'hFFFF_0000 : 32'hFFFF_FFFF]};
        }

        cp_wdata: coverpoint v iff (!is_rd) {
            bins c[] = {32'h0000_0000, 32'h0000_0001, 32'h0000_007F, 32'h0000_0080,
                        32'h0000_00FF, 32'h0000_7FFF, 32'h0000_8000, 32'h0000_FFFF,
                        32'h7FFF_FFFF, 32'h8000_0000, 32'h8000_0001, 32'hFFFF_FFFE,
                        32'hFFFF_FFFF, 32'hFFFF_8000, 32'hFFFF_FF80, 32'h5555_5555};
            bins r0_zero   = {32'h0000_0000};
            bins r1_low16  = {[32'h0000_0001 : 32'h0000_FFFF]};
            bins r2_pos_hi = {[32'h0001_0000 : 32'h7FFF_FFFF]};
            bins r3_neg_lo = {[32'h8000_0000 : 32'hFFFE_FFFF]};
            bins r4_top16  = {[32'hFFFF_0000 : 32'hFFFF_FFFF]};
        }
    endgroup

    // =====================================================================
    // 5. Load: f3 load đủ, extension đủ 0/1, bit dấu đủ 0/1
    // =====================================================================
    covergroup cg_load with function sample (mem_stage_txn t, bit sgn);
        option.per_instance = 1;

        cp_ld_f3: coverpoint t.reg_mem.f3 {
            bins lb  = {F3_000};
            bins lh  = {F3_001};
            bins lw  = {F3_010};
            bins lbu = {F3_100};
            bins lhu = {F3_101};
        }
        cp_ext: coverpoint t.reg_mem.extension {
            bins zext = {1'b0};
            bins sext = {1'b1};
        }
        cp_sgn: coverpoint sgn {
            bins neg = {1'b1};
            bins pos = {1'b0};
        }

        cx_f3_ext:  cross cp_ld_f3, cp_ext;
        cx_sgn_ext: cross cp_sgn, cp_ext;
    endgroup

    // =====================================================================
    // 6. Store: f3 store đủ, mask hợp lệ theo từng f3, dev_sel đủ
    // =====================================================================
    covergroup cg_store with function sample (mem_stage_txn t);
        option.per_instance = 1;

        cp_st_f3: coverpoint t.reg_mem.f3 {
            bins sb = {F3_000};
            bins sh = {F3_001};
            bins sw = {F3_010};
        }

        // SB: ghi 1 byte
        cp_sb_mask: coverpoint t.sram_mask iff (t.reg_mem.f3 == F3_000) {
            bins b0 = {4'b0001};
            bins b1 = {4'b0010};
            bins b2 = {4'b0100};
            bins b3 = {4'b1000};
        }

        // SH: ghi 2 byte (thấp / cao)
        cp_sh_mask: coverpoint t.sram_mask iff (t.reg_mem.f3 == F3_001) {
            bins h_lo = {4'b0011};
            bins h_hi = {4'b1100};
        }

        // SW: ghi 4 byte
        cp_sw_mask: coverpoint t.sram_mask iff (t.reg_mem.f3 == F3_010) {
            bins w = {4'b1111};
        }

        cp_st_dev: coverpoint t.dev_sel {
            bins sram = {DEV_SRAM};
            bins uart = {DEV_UART};
            bins none = {DEV_NONE};
        }

        cx_f3_dev: cross cp_st_f3, cp_st_dev;
    endgroup

    // =====================================================================
    // 7. Function load: mask x dev_sel x extension
    // =====================================================================
    covergroup cg_func_load with function sample (mem_stage_txn t);
        option.per_instance = 1;

        cp_mask: coverpoint t.mask {
            bins b0   = {4'b0001};
            bins b1   = {4'b0010};
            bins b2   = {4'b0100};
            bins b3   = {4'b1000};
            bins h_lo = {4'b0011};
            bins h_hi = {4'b1100};
            bins w    = {4'b1111};
        }
        cp_dev: coverpoint t.dev_sel {
            bins sram = {DEV_SRAM};
            bins uart = {DEV_UART};
            bins none = {DEV_NONE};
        }
        cp_ext: coverpoint t.reg_mem.extension {
            bins zext = {1'b0};
            bins sext = {1'b1};
        }

        cx_mask_dev: cross cp_mask, cp_dev;
        cx_dev_ext:  cross cp_dev, cp_ext;
    endgroup

    // =====================================================================
    // 8. Function store: mask x dev_sel x tất cả case alu
    // =====================================================================
    covergroup cg_func_store with function sample (mem_stage_txn t);
        option.per_instance = 1;

        cp_mask: coverpoint t.sram_mask {
            bins b0   = {4'b0001};
            bins b1   = {4'b0010};
            bins b2   = {4'b0100};
            bins b3   = {4'b1000};
            bins h_lo = {4'b0011};
            bins h_hi = {4'b1100};
            bins w    = {4'b1111};
        }
        cp_dev: coverpoint t.dev_sel {
            bins sram = {DEV_SRAM};
            bins uart = {DEV_UART};
            bins none = {DEV_NONE};
        }
        cp_hi: coverpoint t.reg_mem.alu[31:28] {
            bins h0    = {4'h0};
            bins h4    = {4'h4};
            bins other = default;
        }
        cp_lo: coverpoint t.reg_mem.alu[15:12] {
            bins h0    = {4'h0};
            bins h1    = {4'h1};
            bins other = default;
        }

        cx_mask_dev: cross cp_mask, cp_dev;
        cx_alu_case: cross cp_hi, cp_lo;
    endgroup

    // ---------- Constructor ----------
    function new(mailbox #(mem_stage_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_lsu_ctrl   = new();
        cg_addr_dec   = new();
        cg_read_dev   = new();
        cg_data_val   = new();
        cg_load       = new();
        cg_store      = new();
        cg_func_load  = new();
        cg_func_store = new();
    endfunction

    task run();
        mem_stage_txn t;
        forever begin
            mon2cov.get(t);
            sample_txn(t);
        end
    endtask

    function void sample_txn(mem_stage_txn t);
        int  op;
        bit  sgn;

        op  = get_op(t);
        sgn = 0;
        sample_cnt++;

        cg_lsu_ctrl.sample(t, op);
        cg_addr_dec.sample(t, op);

        if (op != OP_NONE)
            cg_read_dev.sample(t, op);

        // special counters: dev
        if (t.dev_sel == DEV_SRAM) hit_sram++;
        if (t.dev_sel == DEV_UART) hit_uart++;
        if (t.dev_sel == DEV_NONE) hit_none++;

        if (op == OP_LD) begin
            hit_ld++;
            sgn = sign_of(t);
            if (sgn) hit_neg++; else hit_pos++;
            if (t.reg_mem.extension) hit_sext++; else hit_zext++;

            cg_data_val.sample(t.mem_rdata_raw, 1'b1);
            cg_load.sample(t, sgn);
            cg_func_load.sample(t);
        end

        if (op == OP_ST) begin
            hit_st++;
            cg_data_val.sample(t.sram_wdata, 1'b0);
            cg_store.sample(t);
            cg_func_store.sample(t);
        end
    endfunction

    function string hit_str(int h);
        return (h > 0) ? "HIT" : "MISS";
    endfunction

    function void report();
        real   cov_arr[8];
        string names[8];
        string status;
        real   total;
        int    n_pass, n_special;

        cov_arr[0] = cg_lsu_ctrl.get_inst_coverage();
        cov_arr[1] = cg_addr_dec.get_inst_coverage();
        cov_arr[2] = cg_read_dev.get_inst_coverage();
        cov_arr[3] = cg_data_val.get_inst_coverage();
        cov_arr[4] = cg_load.get_inst_coverage();
        cov_arr[5] = cg_store.get_inst_coverage();
        cov_arr[6] = cg_func_load.get_inst_coverage();
        cov_arr[7] = cg_func_store.get_inst_coverage();

        names = '{"cg_lsu_ctrl", "cg_addr_dec", "cg_read_dev", "cg_data_val",
                  "cg_load", "cg_store", "cg_func_load", "cg_func_store"};

        total = 0.0;
        for (int i = 0; i < 8; i++) total += cov_arr[i];
        total = total / 8.0;

        // special summary: 9 mục
        n_special = int'(hit_sram > 0) + int'(hit_uart > 0) + int'(hit_none > 0) +
                    int'(hit_ld > 0)   + int'(hit_st > 0)   + int'(hit_sext > 0) +
                    int'(hit_zext > 0) + int'(hit_neg > 0)  + int'(hit_pos > 0);

        $display("==================================================");
        $display("         MEM_STAGE FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        $display("  %-8s %-18s %8s", "ID", "COVERGROUP", "COV(%)");
        $display("--------------------------------------------------");

        n_pass = 0;
        for (int i = 0; i < 8; i++) begin
            if (cov_arr[i] >= goal) begin
                status = "PASS";
                n_pass++;
            end
            else
                status = "FAIL";
            $display("  %-8s %-18s : %6.2f%%", $sformatf("MEM-%02d", i+1), names[i], cov_arr[i]);
            $display("           status: %s", status);
        end

        $display("--------------------------------------------------");
        $display("  SPECIAL CASE       HITS   STATUS");
        $display("  dev_sram     %8d   %s", hit_sram, hit_str(hit_sram));
        $display("  dev_uart     %8d   %s", hit_uart, hit_str(hit_uart));
        $display("  dev_none     %8d   %s", hit_none, hit_str(hit_none));
        $display("  op_load      %8d   %s", hit_ld,   hit_str(hit_ld));
        $display("  op_store     %8d   %s", hit_st,   hit_str(hit_st));
        $display("  ext_sign     %8d   %s", hit_sext, hit_str(hit_sext));
        $display("  ext_zero     %8d   %s", hit_zext, hit_str(hit_zext));
        $display("  sign_neg     %8d   %s", hit_neg,  hit_str(hit_neg));
        $display("  sign_pos     %8d   %s", hit_pos,  hit_str(hit_pos));

        $display("--------------------------------------------------");
        $display("  Covergroups passed   : %0d / 8", n_pass);
        $display("  Special cases hit    : %0d / 9", n_special);
        $display("  TOTAL (average)      : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT               : %s",
                 (total >= goal && n_special == 9) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction

endclass