`timescale 1ns/1ps

module id_stage_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import id_stage_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    id_stage_if vif(clk);

    id_stage dut (
        .clk            (clk),
        .rst_n          (vif.rst_n),
        .reg_id_i       (vif.reg_id),
        .wb_i           (vif.wb),
        .for_info_ex_i  (vif.for_info_ex),
        .for_info_mem_i (vif.for_info_mem),
        .for_info_wb_i  (vif.for_info_wb),
        .alu_ex_i       (vif.alu_ex),
        .alu_mem_i      (vif.alu_mem),
        .alu_wb_i       (vif.alu_wb),
        .jump_o         (vif.jump),
        .hzd_ctrl_o     (vif.hzd_ctrl),
        .id_reg_i       (vif.id_reg)
    );

    id_stage_assert u_id_stage_assert (
        .clk (clk),
        .valid (vif.valid),
        .rst_n (vif.rst_n),
        .reg_id (vif.reg_id),
        .wb (vif.wb),
        .for_info_ex (vif.for_info_ex),
        .for_info_mem (vif.for_info_mem),
        .for_info_wb (vif.for_info_wb),
        .alu_ex (vif.alu_ex),
        .alu_mem (vif.alu_mem),
        .alu_wb (vif.alu_wb),
        .jump (vif.jump),
        .hzd_ctrl (vif.hzd_ctrl),
        .id_reg (vif.id_reg)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, id_stage_top);
    end

    initial begin
        id_stage_test test;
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
