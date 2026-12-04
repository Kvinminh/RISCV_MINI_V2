module mem_stage_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import mem_stage_pkg::*;

    logic clk = 0;
    always #5 clk = ~clk;

    mem_stage_if vif (clk);

    // mem_stage là tổ hợp, không có clk/rst
    mem_stage dut (
        .reg_mem_i       (vif.reg_mem),
        .sram_rdata_i    (vif.sram_rdata),
        .uart_rdata_i    (vif.uart_rdata),

        .dev_sel_o       (vif.dev_sel),
        .mem_reg_o       (vif.mem_reg),
        .for_mem_reg_o   (vif.for_mem_reg),

        .sram_wdata_o    (vif.sram_wdata),
        .sram_mask_o     (vif.sram_mask),
        .sram_we_o       (vif.sram_we),
        .uart_tx_data_o  (vif.uart_tx_data),
        .uart_tx_valid_o (vif.uart_tx_valid)
    );

    // Probe tín hiệu nội bộ của mem_stage
    assign vif.mask            = dut.mask;
    assign vif.mem_rdata_raw   = dut.mem_rdata_raw;
    assign vif.mem_rdata       = dut.mem_rdata;

    // Chưa có trong RTL. Tie 0 để test compile được.
    assign vif.trap_misaligned = 1'b0;

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, mem_stage_top);
    end

    initial begin
        mem_stage_test test;
        test = new(vif, 2000);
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