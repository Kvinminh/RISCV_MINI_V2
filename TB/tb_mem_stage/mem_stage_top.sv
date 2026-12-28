`timescale 1ns/1ps

module mem_stage_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import mem_stage_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    mem_stage_if vif(clk);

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

    mem_stage_assert u_mem_stage_assert (
        .clk (clk),
        .valid (vif.valid),
        .reg_mem (vif.reg_mem),
        .sram_rdata (vif.sram_rdata),
        .uart_rdata (vif.uart_rdata),
        .dev_sel (vif.dev_sel),
        .mem_reg (vif.mem_reg),
        .for_mem_reg (vif.for_mem_reg),
        .sram_wdata (vif.sram_wdata),
        .sram_mask (vif.sram_mask),
        .sram_we (vif.sram_we),
        .uart_tx_data (vif.uart_tx_data),
        .uart_tx_valid (vif.uart_tx_valid)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, mem_stage_top);
    end

    initial begin
        mem_stage_test test;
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
