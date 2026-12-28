`timescale 1ns/1ps

module decode_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import decode_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    decode_if vif(clk);

    decode dut (
        .ins_i      (vif.ins),
        .deco_o     (vif.deco),
        .rs1_used_o (vif.rs1_used),
        .rs2_used_o (vif.rs2_used),
        .jump_en_o  (vif.jump_en)
    );

    decode_assert u_decode_assert (
        .clk (clk),
        .valid (vif.valid),
        .ins (vif.ins),
        .deco (vif.deco),
        .rs1_used (vif.rs1_used),
        .rs2_used (vif.rs2_used),
        .jump_en (vif.jump_en)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, decode_top);
    end

    initial begin
        decode_test test;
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
