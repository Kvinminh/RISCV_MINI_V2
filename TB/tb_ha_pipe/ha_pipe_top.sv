`timescale 1ns/1ps

module ha_pipe_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import ha_pipe_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    ha_pipe_if vif(clk);

    ha_pipe dut (
        .clk            (clk),
        .rst_n          (vif.rst_n),
        .rs1_addr       (vif.rs1_addr),
        .rs2_addr       (vif.rs2_addr),
        .rs1_used       (vif.rs1_used),
        .rs2_used       (vif.rs2_used),
        .jump_en        (vif.jump_en),
        .br_en          (vif.br_en),
        .br_taken       (vif.br_taken),
        .for_info_ex_i  (vif.for_info_ex),
        .for_info_mem_i (vif.for_info_mem),
        .pc_next        (vif.pc_next),
        .pc_cur         (vif.pc_cur),
        .if_reg         (vif.if_reg),
        .reg_id         (vif.reg_id),
        .id_reg         (vif.id_reg),
        .reg_ex         (vif.reg_ex),
        .ex_reg         (vif.ex_reg),
        .reg_mem        (vif.reg_mem),
        .mem_reg        (vif.mem_reg),
        .reg_wb         (vif.reg_wb)
    );
    // hzd_ctrl là dây nội bộ của DUT, đưa ra để quan sát
    assign vif.hzd_ctrl = dut.u_hazard.hzd_ctrl_o;

    ha_pipe_assert u_ha_pipe_assert (
        .clk (clk),
        .valid (vif.valid),
        .rst_n (vif.rst_n),
        .rs1_addr (vif.rs1_addr),
        .rs2_addr (vif.rs2_addr),
        .rs1_used (vif.rs1_used),
        .rs2_used (vif.rs2_used),
        .jump_en (vif.jump_en),
        .br_en (vif.br_en),
        .br_taken (vif.br_taken),
        .for_info_ex (vif.for_info_ex),
        .for_info_mem (vif.for_info_mem),
        .pc_next (vif.pc_next),
        .if_reg (vif.if_reg),
        .id_reg (vif.id_reg),
        .ex_reg (vif.ex_reg),
        .mem_reg (vif.mem_reg),
        .hzd_ctrl (vif.hzd_ctrl),
        .pc_cur (vif.pc_cur),
        .reg_id (vif.reg_id),
        .reg_ex (vif.reg_ex),
        .reg_mem (vif.reg_mem),
        .reg_wb (vif.reg_wb)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, ha_pipe_top);
    end

    initial begin
        ha_pipe_test test;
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
