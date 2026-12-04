import isa_pkg::*;
import ctrl_pkg::*;
import core_pkg::*;

class ex_stage_test;
    virtual ex_stage_if vif;
    ex_stage_env env;

    int num_txn;
    int direct_pass = 0;
    int direct_fail = 0;

    // Giá trị cơ bản dùng chung cho mọi case
    localparam logic [XLEN-1:0] RS1V = 32'h0000_0011;   // rs1_data
    localparam logic [XLEN-1:0] RS2V = 32'h0000_0022;   // rs2_data
    localparam logic [XLEN-1:0] PCV  = 32'h0000_1000;   // pc_cur
    localparam logic [XLEN-1:0] IMMV = 32'h0000_0005;   // immgen
    localparam logic [XLEN-1:0] MEMV = 32'h0000_00A0;   // alu_mem (MEM forward)
    localparam logic [XLEN-1:0] WBV  = 32'h0000_00B0;   // alu_wb  (WB forward)

    function new(virtual ex_stage_if vif, int num_txn);
        this.vif     = vif;
        this.num_txn = num_txn;
        env          = new(vif, num_txn);
    endfunction

    //////////////////////////////////////////
    // HELPERS
    //////////////////////////////////////////

    // Lệnh cơ bản: ADD, A = rs1, B = rs2, rs1=x1, rs2=x2, rd=x3, không forward
    function id_ex_reg_t base_reg();
        id_ex_reg_t r;
        r = '0;
        r.ex_ctrl.alu_op = ALU_ADD_SUB;
        r.ex_ctrl.sel_a  = RS1_EX;
        r.ex_ctrl.sel_b  = RS2_EX;
        r.f3             = F3_000;
        r.f7_5           = 1'b0;
        r.rs1_addr       = riscv_reg_e'(1);
        r.rs2_addr       = riscv_reg_e'(2);
        r.rd_addr        = riscv_reg_e'(3);
        r.rs1_data       = RS1V;
        r.rs2_data       = RS2V;
        r.pc_cur         = PCV;
        r.pc_4           = PCV + 4;
        r.imm_out        = IMMV;
        return r;
    endfunction

    // Không forward: rd = x7, reg_en = 0
    function for_info_t nofwd();
        for_info_t f;
        f = '0;
        f.rd_addr = riscv_reg_e'(7);
        f.reg_en  = 1'b0;
        f.mem_re  = 1'b0;
        return f;
    endfunction

    // Có ghi vào rd (dùng để forward)
    function for_info_t fwd(int rd);
        for_info_t f;
        f = '0;
        f.rd_addr = riscv_reg_e'(rd);
        f.reg_en  = 1'b1;
        f.mem_re  = 1'b0;
        return f;
    endfunction

    // Giá trị kỳ vọng của ex_reg_o (các field pass-through copy từ reg_ex)
    function ex_mem_reg_t exp_ex(id_ex_reg_t r, logic [XLEN-1:0] alu_v, logic [XLEN-1:0] rs2_v);
        ex_mem_reg_t e;
        e = '0;
        e.pc_4      = r.pc_4;
        e.alu       = alu_v;
        e.rs2_data  = rs2_v;
        e.rd_addr   = r.rd_addr;
        e.extension = r.extension;
        e.mem_ctrl  = r.mem_ctrl;
        e.wb_ctrl   = r.wb_ctrl;
        e.f3        = r.f3;
        return e;
    endfunction

    //////////////////////////////////////////
    // DRIVE / CHECK
    //////////////////////////////////////////

    // ex_stage là tổ hợp: gán input rồi chờ ổn định
    task drive(id_ex_reg_t r, for_info_t fm, for_info_t fw,
               logic [XLEN-1:0] am, logic [XLEN-1:0] aw);
        vif.reg_ex       = r;
        vif.for_info_mem = fm;
        vif.for_info_wb  = fw;
        vif.alu_mem      = am;
        vif.alu_wb       = aw;
        #1;
    endtask

    // So sánh một giá trị scalar
    task direct_check(string name, logic [XLEN-1:0] actual, logic [XLEN-1:0] expected);
        if (actual !== expected) begin
            direct_fail++;
            $error("[DIRECT][FAIL] %s actual=%08h expected=%08h", name, actual, expected);
        end
        else begin
            direct_pass++;
        end
    endtask

    // Một case: drive, rồi check for_ex_a/b, A, B, rs2_fwd và ex_reg (F03-01)
    task run_case(
        string           name,
        id_ex_reg_t      r,
        for_info_t       fm,
        for_info_t       fw,
        logic [XLEN-1:0] am,
        logic [XLEN-1:0] aw,
        forward_e        e_fa,
        forward_e        e_fb,
        logic [XLEN-1:0] e_a,
        logic [XLEN-1:0] e_b,
        logic [XLEN-1:0] e_rs2
    );
        logic [XLEN-1:0] e_alu;
        ex_mem_reg_t     e_reg;

        e_alu = e_a + e_b;            // ALU_ADD_SUB -> ADD
        e_reg = exp_ex(r, e_alu, e_rs2);

        drive(r, fm, fw, am, aw);

        direct_check($sformatf("%s.for_ex_a", name), 32'(vif.for_ex_a), 32'(e_fa));
        direct_check($sformatf("%s.for_ex_b", name), 32'(vif.for_ex_b), 32'(e_fb));
        direct_check($sformatf("%s.A",        name), 32'(vif.A),        32'(e_a));
        direct_check($sformatf("%s.B",        name), 32'(vif.B),        32'(e_b));
        //direct_check($sformatf("%s.rs2_fwd",  name), 32'(vif.rs2_fwd),  32'(e_rs2));

        if (vif.ex_reg !== e_reg) begin
            direct_fail++;
            $error("[DIRECT][FAIL] %s EX_REG actual=%h expected=%h", name, vif.ex_reg, e_reg);
        end
        else begin
            direct_pass++;
        end
    endtask

    //////////////////////////////////////////
    // VF-F01: ALU_MUX CHỌN OPERAND
    //////////////////////////////////////////
    task run_f01();
        id_ex_reg_t r;

        // VF-F01-01 + F01-07: A = alu_mem khi for_ex_a = MEM
        r = base_reg();
        run_case("VF-F01-01/07", r, fwd(1), nofwd(), MEMV, WBV,
                 RD_MEM, RD_EX, MEMV, RS2V, RS2V);

        // VF-F01-02: A = alu_wb khi for_ex_a = WB
        r = base_reg();
        run_case("VF-F01-02", r, nofwd(), fwd(1), MEMV, WBV,
                 RD_WB, RD_EX, WBV, RS2V, RS2V);

        // VF-F01-03: A = rs1_data khi không forward
        r = base_reg();
        run_case("VF-F01-03", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, RS1V, RS2V, RS2V);

        // VF-F01-04: B = alu_mem khi for_ex_b = MEM
        r = base_reg();
        run_case("VF-F01-04", r, fwd(2), nofwd(), MEMV, WBV,
                 RD_EX, RD_MEM, RS1V, MEMV, MEMV);

        // VF-F01-05: B = alu_wb khi for_ex_b = WB
        r = base_reg();
        run_case("VF-F01-05", r, nofwd(), fwd(2), MEMV, WBV,
                 RD_EX, RD_WB, RS1V, WBV, WBV);

        // VF-F01-06 + F01-10: B = rs2_data khi không forward (sel_b = RS2)
        r = base_reg();
        run_case("VF-F01-06/10", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, RS1V, RS2V, RS2V);

        // VF-F01-08: A = pc_cur
        r = base_reg();
        r.ex_ctrl.sel_a = PC_CUR_EX;
        run_case("VF-F01-08", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, PCV, RS2V, RS2V);

        // VF-F01-09: A = 0
        r = base_reg();
        r.ex_ctrl.sel_a = ZERO_EX;
        run_case("VF-F01-09", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, 32'h0, RS2V, RS2V);

        // VF-F01-11: B = immgen
        r = base_reg();
        r.ex_ctrl.sel_b = IMM_EX;
        run_case("VF-F01-11", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, RS1V, IMMV, RS2V);
    endtask

    //////////////////////////////////////////
    // VF-F04: TỔ HỢP NGUỒN A/B (KHÔNG FORWARD)
    //////////////////////////////////////////
    task run_f04();
        id_ex_reg_t r;

        // VF-F04-01: A = rs1_data, B = rs2_data
        r = base_reg();
        run_case("VF-F04-01", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, RS1V, RS2V, RS2V);

        // VF-F04-02: A = rs1_data, B = immgen
        r = base_reg();
        r.ex_ctrl.sel_b = IMM_EX;
        run_case("VF-F04-02", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, RS1V, IMMV, RS2V);

        // VF-F04-03: A = pc_cur, B = rs2_data
        r = base_reg();
        r.ex_ctrl.sel_a = PC_CUR_EX;
        run_case("VF-F04-03", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, PCV, RS2V, RS2V);

        // VF-F04-04: A = pc_cur, B = immgen
        r = base_reg();
        r.ex_ctrl.sel_a = PC_CUR_EX;
        r.ex_ctrl.sel_b = IMM_EX;
        run_case("VF-F04-04", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, PCV, IMMV, RS2V);

        // VF-F04-05: A = 0, B = rs2_data
        r = base_reg();
        r.ex_ctrl.sel_a = ZERO_EX;
        run_case("VF-F04-05", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, 32'h0, RS2V, RS2V);

        // VF-F04-06: A = 0, B = immgen
        r = base_reg();
        r.ex_ctrl.sel_a = ZERO_EX;
        r.ex_ctrl.sel_b = IMM_EX;
        run_case("VF-F04-06", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, 32'h0, IMMV, RS2V);
    endtask

    //////////////////////////////////////////
    // VF-F05: KẾT QUẢ ALU VÀ ĐƯỜNG STORE KHI CÓ FORWARD
    //////////////////////////////////////////
    task run_f05();
        id_ex_reg_t r;

        // VF-F05-01: A từ MEM
        r = base_reg();
        run_case("VF-F05-01", r, fwd(1), nofwd(), MEMV, WBV,
                 RD_MEM, RD_EX, MEMV, RS2V, RS2V);

        // VF-F05-02: A từ WB
        r = base_reg();
        run_case("VF-F05-02", r, nofwd(), fwd(1), MEMV, WBV,
                 RD_WB, RD_EX, WBV, RS2V, RS2V);

        // VF-F05-03: MEM và WB cùng match rs1 -> MEM ưu tiên
        r = base_reg();
        run_case("VF-F05-03", r, fwd(1), fwd(1), MEMV, WBV,
                 RD_MEM, RD_EX, MEMV, RS2V, RS2V);

        // VF-F05-04: rs1 = x0, rd MEM = x0 -> không forward
        r = base_reg();
        r.rs1_addr = riscv_reg_e'(0);
        run_case("VF-F05-04", r, fwd(0), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, RS1V, RS2V, RS2V);

        // VF-F05-05: B từ MEM
        r = base_reg();
        run_case("VF-F05-05", r, fwd(2), nofwd(), MEMV, WBV,
                 RD_EX, RD_MEM, RS1V, MEMV, MEMV);

        // VF-F05-06: B từ WB
        r = base_reg();
        run_case("VF-F05-06", r, nofwd(), fwd(2), MEMV, WBV,
                 RD_EX, RD_WB, RS1V, WBV, WBV);

        // VF-F05-07: MEM và WB cùng match rs2 -> MEM ưu tiên
        r = base_reg();
        run_case("VF-F05-07", r, fwd(2), fwd(2), MEMV, WBV,
                 RD_EX, RD_MEM, RS1V, MEMV, MEMV);

        // VF-F05-08: rs2 = x0, rd MEM = x0 -> không forward
        r = base_reg();
        r.rs2_addr = riscv_reg_e'(0);
        run_case("VF-F05-08", r, fwd(0), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, RS1V, RS2V, RS2V);

        // VF-F05-09: A từ MEM, B từ WB
        r = base_reg();
        run_case("VF-F05-09", r, fwd(1), fwd(2), MEMV, WBV,
                 RD_MEM, RD_WB, MEMV, WBV, WBV);

        // VF-F05-10: A từ WB, B từ MEM
        r = base_reg();
        run_case("VF-F05-10", r, fwd(2), fwd(1), MEMV, WBV,
                 RD_WB, RD_MEM, WBV, MEMV, MEMV);

        // VF-F05-11: rs1 = rs2 = x1, cùng match MEM -> A = B = alu_mem
        r = base_reg();
        r.rs2_addr = riscv_reg_e'(1);
        run_case("VF-F05-11", r, fwd(1), nofwd(), MEMV, WBV,
                 RD_MEM, RD_MEM, MEMV, MEMV, MEMV);

        // VF-F05-12: sel_a = PC, forward MEM bị bỏ qua
        r = base_reg();
        r.ex_ctrl.sel_a = PC_CUR_EX;
        run_case("VF-F05-12", r, fwd(1), nofwd(), MEMV, WBV,
                 RD_MEM, RD_EX, PCV, RS2V, RS2V);

        // VF-F05-13: sel_a = ZERO, forward MEM bị bỏ qua
        r = base_reg();
        r.ex_ctrl.sel_a = ZERO_EX;
        run_case("VF-F05-13", r, fwd(1), nofwd(), MEMV, WBV,
                 RD_MEM, RD_EX, 32'h0, RS2V, RS2V);

        // VF-F05-14 + F05-19: sel_b = IMM, rs2 forward từ MEM
        // B = immgen, nhưng rs2_fwd vẫn lấy alu_mem (đường store)
        r = base_reg();
        r.ex_ctrl.sel_b = IMM_EX;
        r.rs2_addr      = riscv_reg_e'(2);
        run_case("VF-F05-14/19", r, fwd(2), nofwd(), MEMV, WBV,
                 RD_EX, RD_MEM, RS1V, IMMV, MEMV);

        // VF-F05-15: sw, rs2 forward từ MEM -> rs2_fwd = alu_mem
        r = base_reg();
        r.ex_ctrl.sel_b = IMM_EX;
        r.rs2_addr      = riscv_reg_e'(2);
        run_case("VF-F05-15", r, fwd(2), nofwd(), MEMV, WBV,
                 RD_EX, RD_MEM, RS1V, IMMV, MEMV);

        // VF-F05-16: sw, rs2 forward từ WB -> rs2_fwd = alu_wb
        r = base_reg();
        r.ex_ctrl.sel_b = IMM_EX;
        r.rs2_addr      = riscv_reg_e'(2);
        run_case("VF-F05-16", r, nofwd(), fwd(2), MEMV, WBV,
                 RD_EX, RD_WB, RS1V, IMMV, WBV);

        // VF-F05-17: sw, không forward -> rs2_fwd = rs2_data
        r = base_reg();
        r.ex_ctrl.sel_b = IMM_EX;
        r.rs2_addr      = riscv_reg_e'(2);
        run_case("VF-F05-17", r, nofwd(), nofwd(), MEMV, WBV,
                 RD_EX, RD_EX, RS1V, IMMV, RS2V);

        // VF-F05-18: sw, rs1 từ MEM và rs2 từ WB cùng lúc
        // Địa chỉ = alu_mem + imm, data = alu_wb
        r = base_reg();
        r.ex_ctrl.sel_b = IMM_EX;
        r.rs2_addr      = riscv_reg_e'(2);
        run_case("VF-F05-18", r, fwd(1), fwd(2), MEMV, WBV,
                 RD_MEM, RD_WB, MEMV, IMMV, WBV);
    endtask

    //////////////////////////////////////////
    // DIRECT TEST
    //////////////////////////////////////////

    // Đưa DUT về trạng thái trung tính trước khi chạy random
    task direct_idle();
        drive(base_reg(), nofwd(), nofwd(), '0, '0);
    endtask

    task run_direct_tests();
        direct_pass = 0;
        direct_fail = 0;

        direct_idle();

        run_f01();
        
        run_f04();
        run_f05();

        $display("========================================");
        $display("[DIRECT] PASS=%0d FAIL=%0d", direct_pass, direct_fail);
        $display("========================================");
    endtask

    //////////////////////////////////////////
    // RANDOM OOP TEST
    //////////////////////////////////////////

    task run_random_tests();
        $display("");
        $display("============================================================");
        $display("                  EX_STAGE OOP RANDOM TEST");
        $display("============================================================");

        direct_idle();
        env.run();

        repeat (5) @(posedge vif.clk);
        #1;

        $display("[OOP] Random generation completed.");
    endtask

    //////////////////////////////////////////
    // FINAL REPORT
    //////////////////////////////////////////

    task report();
        $display("");
        $display("============================================================");
        $display("                  EX_STAGE FINAL REPORT");
        $display("============================================================");

        $display("[DIRECT] PASS=%0d FAIL=%0d", direct_pass, direct_fail);

        env.scoreboard.report();
        // env.coverage.report();   // bật khi env đã có coverage

        if ((direct_fail == 0) && (env.scoreboard.fail == 0))
            $display("[FINAL] FUNCTIONAL CHECKING = PASS");
        else
            $display("[FINAL] FUNCTIONAL CHECKING = FAIL");

        $display("============================================================");
    endtask

    task run();
        run_direct_tests();
        run_random_tests();
        report();

        if ((direct_fail != 0) || (env.scoreboard.fail != 0))
            $fatal(1, "[EX_STAGE] TEST FAILED: direct=%0d sb=%0d",
                   direct_fail, env.scoreboard.fail);
        else
            $display("[EX_STAGE] ALL TESTS PASSED");
    endtask

endclass