`timescale 1ns/1ps

module if_stage_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import if_stage_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    if_stage_if vif(clk);

    if_stage dut (
        .clk                    (clk),
        .rst_n                  (vif.rst_n),
        .stall_pc_i             (vif.stall_pc),
        .data_control_jump_id_i (vif.jump),
        .ins_i                  (vif.ins),
        .if_reg_o               (vif.if_reg)
    );

    if_stage_assert u_if_stage_assert (
        .clk (clk),
        .valid (vif.valid),
        .rst_n (vif.rst_n),
        .stall_pc (vif.stall_pc),
        .jump (vif.jump),
        .ins (vif.ins),
        .if_reg (vif.if_reg)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, if_stage_top);
    end

    initial begin
        if_stage_test test;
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
