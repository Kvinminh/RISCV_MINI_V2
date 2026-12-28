`timescale 1ns/1ps

module immgen_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import immgen_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    immgen_if vif(clk);

    immgen dut (
        .ins_i     (vif.ins),
        .imm_sel_i (vif.imm_sel),
        .imm_out_o (vif.imm_out)
    );

    immgen_assert u_immgen_assert (
        .clk (clk),
        .valid (vif.valid),
        .ins (vif.ins),
        .imm_sel (vif.imm_sel),
        .imm_out (vif.imm_out)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, immgen_top);
    end

    initial begin
        immgen_test test;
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
