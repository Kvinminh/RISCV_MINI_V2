`timescale 1ns/1ps

module ex_stage_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import ex_stage_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    ex_stage_if vif(clk);

    ex_stage dut (
        .reg_ex_i       (vif.reg_ex),
        .for_info_mem_i (vif.for_info_mem),
        .for_info_wb_i  (vif.for_info_wb),
        .alu_mem_i      (vif.alu_mem),
        .alu_wb_i       (vif.alu_wb),
        .ex_reg_o       (vif.ex_reg)
    );
    // Dây nội bộ của DUT, đưa ra để quan sát
    assign vif.alu_ctrl = dut.alu_ctrl;
    assign vif.A        = dut.A;
    assign vif.B        = dut.B;

    ex_stage_assert u_ex_stage_assert (
        .clk (clk),
        .valid (vif.valid),
        .reg_ex (vif.reg_ex),
        .for_info_mem (vif.for_info_mem),
        .for_info_wb (vif.for_info_wb),
        .alu_mem (vif.alu_mem),
        .alu_wb (vif.alu_wb),
        .alu_ctrl (vif.alu_ctrl),
        .A (vif.A),
        .B (vif.B),
        .ex_reg (vif.ex_reg)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, ex_stage_top);
    end

    initial begin
        ex_stage_test test;
        int      num_txn;
        num_txn = 1000;                             // số txn random
        void'($value$plusargs("NUM=%d", num_txn));  // đổi nhanh: +NUM=5000

        test = new(vif, num_txn);
        test.run();
        $display("                 SIMULATION FINISHED");
        $finish;
    end

    initial begin
        #10000000;
        $error("[TB] TIMEOUT");
        $finish;
    end
endmodule
