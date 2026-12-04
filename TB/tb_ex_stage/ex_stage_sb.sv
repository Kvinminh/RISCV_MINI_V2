



`define CMP(stage, fld, a, e) cmp(stage, fld, 64'(a), 64'(e))

class ex_stage_sb;
    mailbox #(ex_stage_txn) mon2sb;
    ex_stage_ref ex_r;
    //a_ref_model a_r;
    int num_txn;

    int pass;
    int fail;
    int txn_err;
    event done;

     function new(mailbox #(ex_stage_txn) mon2sb,
                 alu_ref_model          a_r,
                 ex_stage_ref           ex_r,
                 int                    num_txn);
        this.mon2sb  = mon2sb;
        this.num_txn = num_txn;
        this.ex_r   = new();
        a_r        = new(); 
        this.ex_r.a_r = a_r;
        this.pass    = 0;
        this.txn_err = 0;
    endfunction

    function void cmp ( string stage, string fld,
                        longint unsigned act, longint unsigned exp_v);
        if ( act !== exp_v) begin
            txn_err++;
             $error("[SB][FAIL][%s] %-12s ACTUAL=%0h  EXPECTED=%0h",
                    stage, fld, act, exp_v);
        end
    endfunction

    // alu_ctrl
    function void chk_ctrl (ex_stage_txn t);
        `CMP("ALU_CTRL", "alu_ctrl", t.alu_ctrl, t.expected_alu_ctrl);
    endfunction

    //fwd
    function void chk_forward(ex_stage_txn t);
        `CMP("FWD", "for_ex_a", t.for_ex_a, t.expected_for_ex_a);
        `CMP("FWD", "for_ex_b", t.for_ex_b, t.expected_for_ex_b);
    endfunction

    //choose A
     function void chk_opA(ex_stage_txn t);
        `CMP("OP_A", "A", t.A, t.expected_A);
    endfunction

    //choose B
      function void chk_opB(ex_stage_txn t);
        `CMP("OP_B", "B", t.B,t.expected_B);
    endfunction

    // alu
    function void chk_alu(ex_stage_txn t);
        // $display("ctrl = %0b , ctrl_exp = %0b",t.alu_ctrl, t.expected_alu_ctrl);
        // $display("A  = %0b   B = %0b", t.A, t.B);
        // $display("A_exp  = %0b   B_exp  = %0b",  t.expected_A, t.expected_B);
        `CMP("ALU", "alu", t.ex_reg.alu, t.expected_alu_result);
        
    endfunction


     task dump_txn(ex_stage_txn t);
        $display("  ---- INPUT ----");
        $display("  alu_op=%0d f3=%0b f7_5=%0b",
                 t.reg_ex.ex_ctrl.alu_op, t.reg_ex.f3, t.reg_ex.f7_5);
        $display("  rs1_addr=%0d rs2_addr=%0d rd_addr=%0d",
                 t.reg_ex.rs1_addr, t.reg_ex.rs2_addr, t.reg_ex.rd_addr);
        $display("  sel_a=%0d sel_b=%0d",
                 t.reg_ex.ex_ctrl.sel_a, t.reg_ex.ex_ctrl.sel_b);
        $display("  for_info_mem: rd=%0d reg_en=%0b | for_info_wb: rd=%0d reg_en=%0b",
                 t.for_info_mem.rd_addr, t.for_info_mem.reg_en,
                 t.for_info_wb.rd_addr,  t.for_info_wb.reg_en);

        $display("  ---- FORWARD  DUT / EXP ----");
        $display("  for_ex_a=%0d / %0d   for_ex_b=%0d / %0d",
                 t.for_ex_a, t.expected_for_ex_a,
                 t.for_ex_b, t.expected_for_ex_b);

        $display("  ---- OPERAND  DUT / EXP ----");
        $display("  A       =%0h / %0h", t.A, t.expected_A);
        $display("  B       =%0h / %0h", t.B, t.expected_B);
        // $display("  rs2_fwd =%0h / %0h", t.rs2_fwd, t.expected_rs2_fwd);

        $display("  ---- ALU  DUT / EXP ----");
        $display("  alu_ctrl=%0d / %0d", t.alu_ctrl, t.expected_alu_ctrl);
        $display("  alu = %0h / %0h", t.ex_reg.alu, t.expected_alu_result);
    endtask


    // function alu_sai(ex_stage_txn t);

    // endfunction 


    task run();
        ex_stage_txn txn;

        repeat (num_txn) begin
            mon2sb.get(txn);
            txn_err = 0;

            // Ref tính toàn bộ expected_*
            ex_r.predict(txn);

            chk_ctrl(txn);
            chk_forward (txn);
            chk_opA     (txn);
            chk_opB     (txn);
            chk_alu     (txn);
            //chk_ex_reg  (txn.ex_reg, txn.expected_ex_reg);

            if (txn_err == 0) begin
                pass++;
            end
            else begin
                fail++;
                $display("[SB] Transaction #%0d FAIL (%0d lỗi), dump:",
                         pass + fail, txn_err);
                dump_txn(txn);
            end
        end

        -> done;
    endtask


    function void report();
        $display(
            "\n[SB] EX_STAGE PASS=%0d FAIL=%0d RESULT=%s",
            pass, fail, (fail == 0) ? "PASS" : "FAIL"
        );
    endfunction




endclass