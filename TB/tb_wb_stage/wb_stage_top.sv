`timescale 1ns/1ps

module wb_stage_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import wb_stage_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    wb_stage_if vif(clk);

    wb_stage dut (
        .wb_i (vif.reg_wb),
        .wb_o (vif.wb)
    );

    wb_stage_assert u_wb_stage_assert (
        .clk (clk),
        .valid (vif.valid),
        .reg_wb (vif.reg_wb),
        .wb (vif.wb)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, wb_stage_top);
    end

    initial begin
        wb_stage_test test;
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
