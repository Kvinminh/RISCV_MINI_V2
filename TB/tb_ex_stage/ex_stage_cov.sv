// class ex_stage_cov;

//     mailbox #(ex_stage_txn) mon2cov;

//     int  sample_cnt = 0;
//     real goal = 90.0;

//     // Đếm các tình huống đặc biệt để báo cáo
//     int hit_fwd_mem = 0;   // A hoặc B lấy từ EX/MEM
//     int hit_fwd_wb  = 0;   // A hoặc B lấy từ MEM/WB
//     int hit_sel_pcz = 0;   // A chọn PC hoặc ZERO (nhánh không forward)
//     int hit_sel_imm = 0;   // B chọn immediate

//     // ------------------------------------------------------------
//     // Handle covergroup instance (tên handle = tên dùng trong report)
//     // ------------------------------------------------------------
//     cg_alu_mux_c  cg_alu_mux;
//     cg_alu_ctrl_c cg_alu_ctrl;

//     // ------------------------------------------------------------
//     // CG1: chọn nguồn, forward, corner và range của đầu ra mux A/B
//     // ------------------------------------------------------------
//     covergroup cg_alu_mux_c with function sample(
//         forward_e    fwd_a,
//         forward_e    fwd_b,
//         logic [1:0]  sel_a,
//         logic [1:0]  sel_b,
//         logic [31:0] A,
//         logic [31:0] B
//     );
//         option.per_instance = 1;

//         cp_fwd_a: coverpoint fwd_a {
//             bins rd_ex  = {RD_EX};
//             bins rd_mem = {RD_MEM};
//             bins rd_wb  = {RD_WB};
//         }
//         cp_fwd_b: coverpoint fwd_b {
//             bins rd_ex  = {RD_EX};
//             bins rd_mem = {RD_MEM};
//             bins rd_wb  = {RD_WB};
//         }
//         cp_sel_a: coverpoint sel_a {
//             bins rs1  = {RS1_EX};
//             bins pc   = {PC_CUR_EX};
//             bins zero = {ZERO_EX};
//         }
//         cp_sel_b: coverpoint sel_b {
//             bins rs2 = {RS2_EX};
//             bins imm = {IMM_EX};
//         }

//         cp_A_corner: coverpoint A {
//             bins c[] = {32'h0000_0000, 32'h0000_0001, 32'hFFFF_FFFF, 32'hFFFF_FFFE,
//                         32'h7FFF_FFFF, 32'h8000_0000, 32'h8000_0001, 32'h0000_001F,
//                         32'h0000_0020, 32'hFFFF_FFE0, 32'hFFFF_F800, 32'h0000_07FF,
//                         32'h5555_5555, 32'hAAAA_AAAA, 32'h0000_FFFF, 32'hFFFF_0000};
//             bins other = default;
//         }
//         cp_B_corner: coverpoint B {
//             bins c[] = {32'h0000_0000, 32'h0000_0001, 32'hFFFF_FFFF, 32'hFFFF_FFFE,
//                         32'h7FFF_FFFF, 32'h8000_0000, 32'h8000_0001, 32'h0000_001F,
//                         32'h0000_0020, 32'hFFFF_FFE0, 32'hFFFF_F800, 32'h0000_07FF,
//                         32'h5555_5555, 32'hAAAA_AAAA, 32'h0000_FFFF, 32'hFFFF_0000};
//             bins other = default;
//         }

//         cp_A_range: coverpoint A {
//             bins r0_zero   = {32'h0000_0000};
//             bins r1_low16  = {[32'h0000_0001 : 32'h0000_FFFF]};
//             bins r2_pos_hi = {[32'h0001_0000 : 32'h7FFF_FFFF]};
//             bins r3_neg_lo = {[32'h8000_0000 : 32'hFFFE_FFFF]};
//             bins r4_top16  = {[32'hFFFF_0000 : 32'hFFFF_FFFF]};
//         }
//         cp_B_range: coverpoint B {
//             bins r0_zero   = {32'h0000_0000};
//             bins r1_low16  = {[32'h0000_0001 : 32'h0000_FFFF]};
//             bins r2_pos_hi = {[32'h0001_0000 : 32'h7FFF_FFFF]};
//             bins r3_neg_lo = {[32'h8000_0000 : 32'hFFFE_FFFF]};
//             bins r4_top16  = {[32'hFFFF_0000 : 32'hFFFF_FFFF]};
//         }

//         cp_sel_a_rs1: coverpoint sel_a { bins rs1 = {RS1_EX}; }
//         cp_sel_b_rs2: coverpoint sel_b { bins rs2 = {RS2_EX}; }
//         cp_sel_b_imm: coverpoint sel_b { bins imm = {IMM_EX}; }

//         cx_fwd_ab:       cross cp_fwd_a, cp_fwd_b;
//         cx_A_corner:     cross cp_sel_a_rs1, cp_fwd_a, cp_A_corner;
//         cx_A_range:      cross cp_sel_a_rs1, cp_fwd_a, cp_A_range;
//         cx_B_corner:     cross cp_sel_b_rs2, cp_fwd_b, cp_B_corner;
//         cx_B_range:      cross cp_sel_b_rs2, cp_fwd_b, cp_B_range;
//         cx_B_imm_corner: cross cp_sel_b_imm, cp_B_corner;
//     endgroup

//     // ------------------------------------------------------------
//     // CG2: alu_ctrl theo tổ hợp op / f3 / f7_5, đầu ra thực tế của DUT
//     // ------------------------------------------------------------
//     covergroup cg_alu_ctrl_c with function sample(ex_stage_txn t);
//         option.per_instance = 1;

//         cp_op: coverpoint t.reg_ex.ex_ctrl.alu_op {
//             bins add_sub = {ALU_ADD_SUB};
//             bins rtype   = {ALU_RTYPE};
//             bins itype   = {ALU_ITYPE};
//         }
//         cp_f3: coverpoint t.reg_ex.f3 {
//             bins f3[] = {[0:7]};
//         }
//         cp_f7: coverpoint t.reg_ex.f7_5 {
//             bins f7_0 = {1'b0};
//             bins f7_1 = {1'b1};
//         }
//         cp_out: coverpoint t.alu_ctrl {
//             bins o_add  = {ALU_ADD};
//             bins o_sub  = {ALU_SUB};
//             bins o_sll  = {ALU_SLL};
//             bins o_slt  = {ALU_SLT};
//             bins o_sltu = {ALU_SLTU};
//             bins o_xor  = {ALU_XOR};
//             bins o_srl  = {ALU_SRL};
//             bins o_sra  = {ALU_SRA};
//             bins o_or   = {ALU_OR};
//             bins o_and  = {ALU_AND};
//         }

//         // R-type: {f7_5, f3} -> alu_ctrl
//         cp_op_rtype: coverpoint t.reg_ex.ex_ctrl.alu_op {
//             bins rtype = {ALU_RTYPE};
//         }
//         cp_rkey: coverpoint {t.reg_ex.f7_5, t.reg_ex.f3} {
//             bins r_add  = {4'b0_000};
//             bins r_sub  = {4'b1_000};
//             bins r_sll  = {4'b0_001};
//             bins r_slt  = {4'b0_010};
//             bins r_sltu = {4'b0_011};
//             bins r_xor  = {4'b0_100};
//             bins r_srl  = {4'b0_101};
//             bins r_sra  = {4'b1_101};
//             bins r_or   = {4'b0_110};
//             bins r_and  = {4'b0_111};
//         }
//         cx_rtype: cross cp_op_rtype, cp_rkey;

//         // I-type: f7_5 chỉ có nghĩa với SRAI (f3 = 101), các f3 khác phải bỏ qua bit này
//         cp_op_itype: coverpoint t.reg_ex.ex_ctrl.alu_op {
//             bins itype = {ALU_ITYPE};
//         }
//         cp_ikey: coverpoint {t.reg_ex.f7_5, t.reg_ex.f3} {
//             bins i_addi  = {4'b0_000};
//             bins i_slli  = {4'b0_001};
//             bins i_slti  = {4'b0_010};
//             bins i_sltiu = {4'b0_011};
//             bins i_xori  = {4'b0_100};
//             bins i_srli  = {4'b0_101};
//             bins i_srai  = {4'b1_101};
//             bins i_ori   = {4'b0_110};
//             bins i_andi  = {4'b0_111};
//             // f7_5 = 1 với f3 khác 101: RTL phải bỏ qua bit này
//             bins i_f7_ign[] = {4'b1_000, 4'b1_010, 4'b1_011,
//                                4'b1_100, 4'b1_110, 4'b1_111};
//         }
//         cx_itype: cross cp_op_itype, cp_ikey;

//         // ADD/SUB: f7_5 quyết định ADD (0) hay SUB (1), f3 chỉ dùng giá trị 000
//         cp_op_addsub: coverpoint t.reg_ex.ex_ctrl.alu_op {
//             bins addsub = {ALU_ADD_SUB};
//         }
//         cp_addsub_f3: coverpoint t.reg_ex.f3 {
//             bins f3_000 = {3'b000};
//         }
//         cp_addsub_out: coverpoint t.alu_ctrl {
//             bins add = {ALU_ADD};
//             bins sub = {ALU_SUB};
//         }
//         cx_addsub: cross cp_op_addsub, cp_addsub_f3, cp_f7, cp_addsub_out;
//     endgroup

//     // ------------------------------------------------------------
//     function new(mailbox #(ex_stage_txn) mon2cov);
//         this.mon2cov = mon2cov;

//         cg_alu_mux  = new();
//         cg_alu_ctrl = new();
//     endfunction

//     function void sample_txn(ex_stage_txn txn);
//         forward_e   fa, fb;
//         logic [1:0] sa, sb;

//         fa = forward_e'(txn.for_ex_a);
//         fb = forward_e'(txn.for_ex_b);
//         sa = txn.reg_ex.ex_ctrl.sel_a;
//         sb = txn.reg_ex.ex_ctrl.sel_b;

//         cg_alu_mux.sample(fa, fb, sa, sb, txn.A, txn.B);
//         cg_alu_ctrl.sample(txn);
//         sample_cnt++;

//         if (fa == RD_MEM || fb == RD_MEM) hit_fwd_mem++;
//         if (fa == RD_WB  || fb == RD_WB)  hit_fwd_wb++;
//         if (sa == PC_CUR_EX || sa == ZERO_EX) hit_sel_pcz++;
//         if (sb == IMM_EX) hit_sel_imm++;
//     endfunction

//     task run();
//         ex_stage_txn txn;
//         forever begin
//             mon2cov.get(txn);
//             sample_txn(txn);
//         end
//     endtask

//     function string hit_str(int n);
//         return (n > 0) ? "HIT" : "NOT HIT";
//     endfunction

//     function void report();
//         real   cov_arr[2];
//         string names[2];
//         string status;
//         real   total;
//         int    n_pass;
//         int    n_special;

//         cov_arr[0] = cg_alu_mux.get_inst_coverage();
//         cov_arr[1] = cg_alu_ctrl.get_inst_coverage();
//         names      = '{"cg_alu_mux", "cg_alu_ctrl"};

//         total  = (cov_arr[0] + cov_arr[1]) / 2.0;
//         n_pass = 0;

//         $display("==================================================");
//         $display("         EX_STAGE FUNCTIONAL COVERAGE REPORT");
//         $display("==================================================");
//         $display("  Transactions sampled : %0d", sample_cnt);
//         $display("--------------------------------------------------");
//         $display("  %-8s %-18s %8s", "ID", "COVERGROUP", "COV(%)");
//         $display("--------------------------------------------------");

//         for (int i = 0; i < 2; i++) begin
//             if (cov_arr[i] >= goal) begin
//                 status = "PASS";
//                 n_pass++;
//             end
//             else
//                 status = "FAIL";
//             $display("  %-8s %-18s : %6.2f%%", $sformatf("EX-%02d", i+1), names[i], cov_arr[i]);
//             $display("           status: %s", status);
//         end

//         $display("--------------------------------------------------");
//         $display("  SPECIAL CASE       HITS   STATUS");
//         $display("  fwd_mem      %8d   %s", hit_fwd_mem, hit_str(hit_fwd_mem));
//         $display("  fwd_wb       %8d   %s", hit_fwd_wb,  hit_str(hit_fwd_wb));
//         $display("  sel_pc_zero  %8d   %s", hit_sel_pcz, hit_str(hit_sel_pcz));
//         $display("  sel_imm      %8d   %s", hit_sel_imm, hit_str(hit_sel_imm));

//         n_special = int'(hit_fwd_mem > 0) + int'(hit_fwd_wb > 0) +
//                     int'(hit_sel_pcz > 0) + int'(hit_sel_imm > 0);

//         $display("--------------------------------------------------");
//         $display("  Covergroups passed   : %0d / 2", n_pass);
//         $display("  Special cases hit    : %0d / 4", n_special);
//         $display("  TOTAL (average)      : %6.2f%% (goal %0.1f%%)", total, goal);
//         $display("  RESULT               : %s",
//                  (total >= goal && n_special == 4) ? "PASS" : "FAIL");
//         $display("==================================================");
//     endfunction

// endclass









class ex_stage_cov;
    mailbox #(ex_stage_txn) mon2cov;

    // ---------- Corner case ----------
    localparam int N_CORNER = 16;
    localparam logic [31:0] CORNER_VAL [N_CORNER] = '{
        32'h0000_0000, 32'h0000_0001, 32'hFFFF_FFFF, 32'hFFFF_FFFE,
        32'h7FFF_FFFF, 32'h8000_0000, 32'h8000_0001, 32'h0000_001F,
        32'h0000_0020, 32'hFFFF_FFE0, 32'hFFFF_F800, 32'h0000_07FF,
        32'h5555_5555, 32'hAAAA_AAAA, 32'h0000_FFFF, 32'hFFFF_0000
    };

    int sample_cnt = 0;
    real goal = 90.0;

    // ---------- Special case hit counters ----------
    int hit_fwd_mem = 0;   // A hoặc B lấy từ EX/MEM
    int hit_fwd_wb  = 0;   // A hoặc B lấy từ MEM/WB
    int hit_sel_pcz = 0;   // A chọn PC hoặc ZERO
    int hit_sel_imm = 0;   // B chọn immediate

    // ---------- Corner hit counters (đếm số lần mỗi corner xuất hiện) ----------
    int corner_hit_a [N_CORNER];
    int corner_hit_b [N_CORNER];

    covergroup cg_alu_mux with function sample (ex_stage_txn t);
        option.per_instance = 1;

        cp_fwd_a: coverpoint t.for_ex_a {
            bins rd_ex  = {RD_EX};
            bins rd_mem = {RD_MEM};
            bins rd_wb  = {RD_WB};
        }
        cp_fwd_b: coverpoint t.for_ex_b {
            bins rd_ex  = {RD_EX};
            bins rd_mem = {RD_MEM};
            bins rd_wb  = {RD_WB};
        }
        cp_sel_a: coverpoint t.reg_ex.ex_ctrl.sel_a {
            bins rs1  = {RS1_EX};
            bins pc   = {PC_CUR_EX};
            bins zero = {ZERO_EX};
        }
        cp_sel_b: coverpoint t.reg_ex.ex_ctrl.sel_b {
            bins rs2 = {RS2_EX};
            bins imm = {IMM_EX};
        }

        cp_A_corner: coverpoint t.A {
            bins c[] = {32'h0000_0000, 32'h0000_0001, 32'hFFFF_FFFF, 32'hFFFF_FFFE,
                        32'h7FFF_FFFF, 32'h8000_0000, 32'h8000_0001, 32'h0000_001F,
                        32'h0000_0020, 32'hFFFF_FFE0, 32'hFFFF_F800, 32'h0000_07FF,
                        32'h5555_5555, 32'hAAAA_AAAA, 32'h0000_FFFF, 32'hFFFF_0000};
            bins other = default;
        }
        cp_B_corner: coverpoint t.B {
            bins c[] = {32'h0000_0000, 32'h0000_0001, 32'hFFFF_FFFF, 32'hFFFF_FFFE,
                        32'h7FFF_FFFF, 32'h8000_0000, 32'h8000_0001, 32'h0000_001F,
                        32'h0000_0020, 32'hFFFF_FFE0, 32'hFFFF_F800, 32'h0000_07FF,
                        32'h5555_5555, 32'hAAAA_AAAA, 32'h0000_FFFF, 32'hFFFF_0000};
            bins other = default;
        }

        cp_A_range: coverpoint t.A {
            bins r0_zero   = {32'h0000_0000};
            bins r1_low16  = {[32'h0000_0001 : 32'h0000_FFFF]};
            bins r2_pos_hi = {[32'h0001_0000 : 32'h7FFF_FFFF]};
            bins r3_neg_lo = {[32'h8000_0000 : 32'hFFFE_FFFF]};
            bins r4_top16  = {[32'hFFFF_0000 : 32'hFFFF_FFFF]};
        }
        cp_B_range: coverpoint t.B {
            bins r0_zero   = {32'h0000_0000};
            bins r1_low16  = {[32'h0000_0001 : 32'h0000_FFFF]};
            bins r2_pos_hi = {[32'h0001_0000 : 32'h7FFF_FFFF]};
            bins r3_neg_lo = {[32'h8000_0000 : 32'hFFFE_FFFF]};
            bins r4_top16  = {[32'hFFFF_0000 : 32'hFFFF_FFFF]};
        }

        // cx_data_A / cx_data_B đã bỏ: cross range x corner gần như toàn bin không thể đạt
        cx_choose_A: cross cp_fwd_a, cp_sel_a;
        cx_choose_B: cross cp_fwd_b, cp_sel_b;
    endgroup

    covergroup cg_alu_ctrl with function sample (ex_stage_txn t);
        option.per_instance = 1;

        cp_op: coverpoint t.reg_ex.ex_ctrl.alu_op {
            bins add_sub = {ALU_ADD_SUB};
            bins rtype   = {ALU_RTYPE};
            bins itype   = {ALU_ITYPE};
        }
        cp_f3: coverpoint t.reg_ex.f3 {
            bins f3[] = {[0:7]};
        }
        cp_f7: coverpoint t.reg_ex.f7_5 {
            bins f7_0 = {1'b0};
            bins f7_1 = {1'b1};
        }
        cp_out: coverpoint t.alu_ctrl {
            bins o_add  = {ALU_ADD};
            bins o_sub  = {ALU_SUB};
            bins o_sll  = {ALU_SLL};
            bins o_slt  = {ALU_SLT};
            bins o_sltu = {ALU_SLTU};
            bins o_xor  = {ALU_XOR};
            bins o_srl  = {ALU_SRL};
            bins o_sra  = {ALU_SRA};
            bins o_or   = {ALU_OR};
            bins o_and  = {ALU_AND};
        }

        cx_ctrl: cross cp_op, cp_f3, cp_f7;
    endgroup

    covergroup cg_function with function sample (ex_stage_txn t);
        option.per_instance = 1;

        cp_f_dataA: coverpoint {t.for_ex_a, t.reg_ex.ex_ctrl.sel_a} {
            bins A_rs1          = {{RD_EX,  RS1_EX}};
            bins A_fwd_mem      = {{RD_MEM, RS1_EX}};
            bins A_fwd_wb       = {{RD_WB,  RS1_EX}};
            bins A_rs1_pc       = {{RD_EX,  PC_CUR_EX}};
            bins A_fwd_mem_pc   = {{RD_MEM, PC_CUR_EX}};
            bins A_fwd_wb_pc    = {{RD_WB,  PC_CUR_EX}};
            bins A_rs1_zero     = {{RD_EX,  ZERO_EX}};
            bins A_fwd_mem_zero = {{RD_MEM, ZERO_EX}};
            bins A_fwd_wb_zero  = {{RD_WB,  ZERO_EX}};
        }

        cp_f_dataB: coverpoint {t.for_ex_b, t.reg_ex.ex_ctrl.sel_b} {
            bins B_rs2          = {{RD_EX,  RS2_EX}};
            bins B_fwd_mem      = {{RD_MEM, RS2_EX}};
            bins B_fwd_wb       = {{RD_WB,  RS2_EX}};
            bins B_rs2_imm      = {{RD_EX,  IMM_EX}};
            bins B_fwd_mem_imm  = {{RD_MEM, IMM_EX}};
            bins B_fwd_wb_imm   = {{RD_WB,  IMM_EX}};
        }
    endgroup

    function new(mailbox #(ex_stage_txn) mon2cov);
        this.mon2cov = mon2cov;
        cg_alu_mux   = new();
        cg_alu_ctrl  = new();
        cg_function  = new();
    endfunction

    task run();
        ex_stage_txn t;
        forever begin
            mon2cov.get(t);
            sample_txn(t);
        end
    endtask

    function void sample_txn(ex_stage_txn t);
        cg_alu_mux.sample(t);
        cg_alu_ctrl.sample(t);
        cg_function.sample(t);
        sample_cnt++;

        // special cases
        if (t.for_ex_a == RD_MEM || t.for_ex_b == RD_MEM) hit_fwd_mem++;
        if (t.for_ex_a == RD_WB  || t.for_ex_b == RD_WB)  hit_fwd_wb++;
        if (t.reg_ex.ex_ctrl.sel_a == PC_CUR_EX || t.reg_ex.ex_ctrl.sel_a == ZERO_EX) hit_sel_pcz++;
        if (t.reg_ex.ex_ctrl.sel_b == IMM_EX) hit_sel_imm++;

        // corner cases
        for (int i = 0; i < N_CORNER; i++) begin
            if (t.A == CORNER_VAL[i]) corner_hit_a[i]++;
            if (t.B == CORNER_VAL[i]) corner_hit_b[i]++;
        end
    endfunction

    function string hit_str(int h);
        return (h > 0) ? "HIT" : "MISS";
    endfunction

    function void report();
        real   cov_arr[3];
        string names[3];
        string status;
        real   total;
        int    n_pass, n_special, n_corner_a, n_corner_b;
        bit    corner_pass;

        cov_arr[0] = cg_alu_mux.get_inst_coverage();
        cov_arr[1] = cg_alu_ctrl.get_inst_coverage();
        cov_arr[2] = cg_function.get_inst_coverage();
        names      = '{"cg_alu_mux", "cg_alu_ctrl", "cg_function"};
        total      = (cov_arr[0] + cov_arr[1] + cov_arr[2]) / 3.0;

        // corner summary
        n_corner_a = 0;
        n_corner_b = 0;
        for (int i = 0; i < N_CORNER; i++) begin
            if (corner_hit_a[i] > 0) n_corner_a++;
            if (corner_hit_b[i] > 0) n_corner_b++;
        end
        corner_pass = (n_corner_a == N_CORNER) && (n_corner_b == N_CORNER);

        // special summary
        n_special = int'(hit_fwd_mem > 0) + int'(hit_fwd_wb > 0) +
                    int'(hit_sel_pcz > 0) + int'(hit_sel_imm > 0);

        $display("==================================================");
        $display("         EX_STAGE FUNCTIONAL COVERAGE REPORT");
        $display("==================================================");
        $display("  Transactions sampled : %0d", sample_cnt);
        $display("--------------------------------------------------");
        $display("  %-8s %-18s %8s", "ID", "COVERGROUP", "COV(%)");
        $display("--------------------------------------------------");

        n_pass = 0;
        for (int i = 0; i < 3; i++) begin
            if (cov_arr[i] >= goal) begin
                status = "PASS";
                n_pass++;
            end
            else
                status = "FAIL";
            $display("  %-8s %-18s : %6.2f%%", $sformatf("EX-%02d", i+1), names[i], cov_arr[i]);
            $display("           status: %s", status);
        end

        $display("--------------------------------------------------");
        $display("  CORNER CASE   VALUE      A      B");
        for (int i = 0; i < N_CORNER; i++)
            $display("  #%02d           %08h %-5s  %-5s", i, CORNER_VAL[i],
                     hit_str(corner_hit_a[i]), hit_str(corner_hit_b[i]));

        $display("--------------------------------------------------");
        $display("  SPECIAL CASE       HITS   STATUS");
        $display("  fwd_mem      %8d   %s", hit_fwd_mem, hit_str(hit_fwd_mem));
        $display("  fwd_wb       %8d   %s", hit_fwd_wb,  hit_str(hit_fwd_wb));
        $display("  sel_pc_zero  %8d   %s", hit_sel_pcz, hit_str(hit_sel_pcz));
        $display("  sel_imm      %8d   %s", hit_sel_imm, hit_str(hit_sel_imm));

        $display("--------------------------------------------------");
        $display("  Covergroups passed   : %0d / 3", n_pass);
        $display("  Special cases hit    : %0d / 4", n_special);
        $display("  Corner A hit         : %0d / %0d", n_corner_a, N_CORNER);
        $display("  Corner B hit         : %0d / %0d", n_corner_b, N_CORNER);
        $display("  TOTAL (average)      : %6.2f%% (goal %0.1f%%)", total, goal);
        $display("  RESULT               : %s",
                 (total >= goal && n_special == 4 && corner_pass) ? "PASS" : "FAIL");
        $display("==================================================");
    endfunction

endclass










