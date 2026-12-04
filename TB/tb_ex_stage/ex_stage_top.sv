module ex_stage_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import ex_stage_pkg::*;

    logic clk = 0;
    always #5 clk = ~clk;

    ex_stage_if vif(clk);

    // ex_stage là tổ hợp, không có clk/rst
    ex_stage dut (
        .reg_ex_i       (vif.reg_ex),
        .for_info_mem_i (vif.for_info_mem),
        .for_info_wb_i  (vif.for_info_wb),
        .alu_mem_i      (vif.alu_mem),
        .alu_wb_i       (vif.alu_wb),
        .ex_reg_o       (vif.ex_reg)
    );

    // Probe tín hiệu nội bộ của ex_stage
    assign vif.for_ex_a = dut.for_ex_a;
    assign vif.for_ex_b = dut.for_ex_b;
    assign vif.A        = dut.A;
    assign vif.B        = dut.B;
    // assign vif.rs2_fwd  = dut.rs2_fwd;
    assign vif.alu_ctrl = dut.alu_ctrl;

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, ex_stage_top);
    end


    initial begin
        ex_stage_test test;
        test = new(vif,200);
        test.run();

        $display("");
        $display("============================================================");
        $display("                 SIMULATION FINISHED");
        $display("============================================================");
        $finish;
    end

    // Timeout: 10,000,000 ns, clock 10 ns
    initial begin
        #10000000;
        $error("[TB] TIMEOUT");
        $finish;
    end
endmodule