`timescale 1ns/1ps

module hz_fwd_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import hz_fwd_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    hz_fwd_if vif(clk);

    hz_fwd dut (
        .clk          (clk),
        .rst_n        (1'b1),
        .rs1_addr     (vif.rs1_addr),
        .rs2_addr     (vif.rs2_addr),
        .rs1_used     (vif.rs1_used),
        .rs2_used     (vif.rs2_used),
        .jump_en      (vif.jump_en),
        .br_en        (vif.br_en),
        .br_taken     (vif.br_taken),
        .for_info_ex  (vif.for_info_ex),
        .for_info_mem (vif.for_info_mem),
        .for_info_wb  (vif.for_info_wb),
        .for_id_a     (vif.for_id_a),
        .for_id_b     (vif.for_id_b),
        .for_ex_a     (vif.for_ex_a),
        .for_ex_b     (vif.for_ex_b),
        .hzd_ctrl     (vif.hzd_ctrl)
    );

    hz_fwd_assert u_hz_fwd_assert (
        .clk (clk),
        .valid (vif.valid),
        .rs1_addr (vif.rs1_addr),
        .rs2_addr (vif.rs2_addr),
        .rs1_used (vif.rs1_used),
        .rs2_used (vif.rs2_used),
        .jump_en (vif.jump_en),
        .br_en (vif.br_en),
        .br_taken (vif.br_taken),
        .for_info_ex (vif.for_info_ex),
        .for_info_mem (vif.for_info_mem),
        .for_info_wb (vif.for_info_wb),
        .hzd_ctrl (vif.hzd_ctrl),
        .for_id_a (vif.for_id_a),
        .for_id_b (vif.for_id_b),
        .for_ex_a (vif.for_ex_a),
        .for_ex_b (vif.for_ex_b)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, hz_fwd_top);
    end

    initial begin
        hz_fwd_test test;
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
