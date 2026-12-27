`timescale 1ns/1ps

module alu_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import alu_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    alu_if vif(clk);

    alu dut (
        .alu_ctrl_i   (vif.alu_ctrl),
        .A            (vif.A),
        .B            (vif.B),
        .alu_result_o (vif.alu)
    );

    alu_assert u_alu_assert (
        .clk          (clk),
        .valid        (vif.valid),
        .alu_ctrl_i   (vif.alu_ctrl),
        .A            (vif.A),
        .B            (vif.B),
        .alu_result_o (vif.alu)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, alu_top);
    end

    initial begin
        alu_test test;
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