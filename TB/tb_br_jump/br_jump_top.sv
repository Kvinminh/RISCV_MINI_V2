`timescale 1ns/1ps

module br_jump_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import br_jump_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    br_jump_if vif(clk);

    br_jump dut (
        .rs1_data   (vif.rs1_data),
        .rs2_data   (vif.rs2_data),
        .alu_ex     (vif.alu_ex),
        .alu_mem    (vif.alu_mem),
        .alu_wb     (vif.alu_wb),
        .for_id_a   (vif.for_id_a),
        .for_id_b   (vif.for_id_b),
        .f3         (vif.f3),
        .br_en      (vif.br_en),
        .jalr       (vif.jalr),
        .pc_cur     (vif.pc_cur),
        .imm        (vif.imm),
        .compare_a  (vif.compare_a),
        .compare_b  (vif.compare_b),
        .br_taken   (vif.br_taken),
        .addr_a     (vif.addr_a),
        .addr_b     (vif.addr_b),
        .pc_jump    (vif.pc_jump)
    );

    br_jump_assert u_br_jump_assert (
        .clk (clk),
        .valid (vif.valid),
        .rs1_data (vif.rs1_data),
        .rs2_data (vif.rs2_data),
        .alu_ex (vif.alu_ex),
        .alu_mem (vif.alu_mem),
        .alu_wb (vif.alu_wb),
        .for_id_a (vif.for_id_a),
        .for_id_b (vif.for_id_b),
        .f3 (vif.f3),
        .br_en (vif.br_en),
        .jalr (vif.jalr),
        .pc_cur (vif.pc_cur),
        .imm (vif.imm),
        .compare_a (vif.compare_a),
        .compare_b (vif.compare_b),
        .br_taken (vif.br_taken),
        .addr_a (vif.addr_a),
        .addr_b (vif.addr_b),
        .pc_jump (vif.pc_jump)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, br_jump_top);
    end

    initial begin
        br_jump_test test;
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
