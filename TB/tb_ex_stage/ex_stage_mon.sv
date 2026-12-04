// class ex_stage_mon;
//     virtual ex_stage_if.MON vif;
//     mailbox #(ex_stage_txn) mon2sb;
//     mailbox #(ex_stage_txn) mon2cov;
//     int num_txn;

//     function new(
//         virtual ex_stage_if.MON vif,
//         mailbox #(ex_stage_txn) mon2sb,
//         mailbox #(ex_stage_txn) mon2cov,
//         int num_txn
//     );
//         this.vif      = vif;
//         this.mon2sb   = mon2sb;
//         this.mon2cov  = mon2cov;
//         this.num_txn  = num_txn;
//     endfunction

//     task run();
//         ex_stage_txn txn;
//         repeat(num_txn) begin
//             @(posedge vif.clk) #1;
//             txn = new();

//             // input
//             txn.reg_ex       = vif.reg_ex;
//             txn.for_info_mem = vif.for_info_mem;
//             txn.for_info_wb  = vif.for_info_wb;
//             txn.alu_mem      = vif.alu_mem;
//             txn.alu_wb       = vif.alu_wb;
//             // txn.pc4_mem      = vif.pc4_mem;
//             // txn.sel_wb_mem   = vif.sel_wb_mem;
//             // txn.rd_data_wb   = vif.rd_data_wb;

//             // output quan sát từ DUT
//             txn.ex_reg       = vif.ex_reg;
//             txn.for_ex_a     = vif.for_ex_a;
//             txn.for_ex_b     = vif.for_ex_b;
//             txn.A            = vif.A;
//             txn.B            = vif.B;
//             txn.rs2_fwd      = vif.rs2_fwd;
//             txn.alu_ctrl     = vif.alu_ctrl;

//             mon2sb.put(txn);
//             mon2cov.put(txn.clone());
//         end
//     endtask
// endclass







class ex_stage_mon;
    virtual ex_stage_if.MON vif;
    mailbox #(ex_stage_txn) mon2sb;
    mailbox #(ex_stage_txn) mon2cov;
    int num_txn;

    function new(
        virtual ex_stage_if.MON vif,
        mailbox #(ex_stage_txn) mon2sb,
        mailbox #(ex_stage_txn) mon2cov,
        int num_txn
    );
        this.vif     = vif;
        this.mon2sb  = mon2sb;
        this.mon2cov = mon2cov;
        this.num_txn = num_txn;
    endfunction

    task run();
        ex_stage_txn txn;
        repeat (num_txn) begin
            @(posedge vif.clk) #1;
            txn = new();

            // ---- Input (tín hiệu đưa vào DUT) ----
            txn.reg_ex       = vif.reg_ex;
            txn.for_info_mem = vif.for_info_mem;
            txn.for_info_wb  = vif.for_info_wb;
            txn.alu_mem      = vif.alu_mem;
            txn.alu_wb       = vif.alu_wb;

            // ---- Output (quan sát từ DUT) ----
            txn.ex_reg   = vif.ex_reg;
            txn.for_ex_a = vif.for_ex_a;
            txn.for_ex_b = vif.for_ex_b;
            txn.A        = vif.A;
            txn.B        = vif.B;
            txn.alu_ctrl = vif.alu_ctrl;
            // txn.alu_result = vif.alu_result;


        // $display("[DBG] t=%0t | mon: A=%0d B=%0d ctrl=%0d res=%0d | u_alu: A=%0d B=%0d ctrl=%0d res=%0d",
        // $time, txn.A, txn.B, txn.alu_ctrl, txn.alu_result,
        // ex_stage_top.dut.u_alu.A, ex_stage_top.dut.u_alu.B,
        // ex_stage_top.dut.u_alu.alu_ctrl_i, ex_stage_top.dut.u_alu.alu_result_o);

            mon2sb.put(txn);
            mon2cov.put(txn);
        end
    endtask
endclass