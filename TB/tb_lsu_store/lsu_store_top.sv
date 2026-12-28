`timescale 1ns/1ps

module lsu_store_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import lsu_store_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    lsu_store_if vif(clk);

    lsu_store dut (
        .f3             (vif.f3),
        .addr           (vif.addr),
        .rs2_data       (vif.rs2_data),
        .mem_re         (vif.mem_re),
        .mem_wri        (vif.mem_wri),
        .mask           (vif.mask),
        .dev_sel        (vif.dev_sel),
        .sram_wdata     (vif.sram_wdata),
        .sram_mask      (vif.sram_mask),
        .sram_we        (vif.sram_we),
        .uart_tx_data   (vif.uart_tx_data),
        .uart_tx_valid  (vif.uart_tx_valid)
    );

    lsu_store_assert u_lsu_store_assert (
        .clk (clk),
        .valid (vif.valid),
        .f3 (vif.f3),
        .addr (vif.addr),
        .rs2_data (vif.rs2_data),
        .mem_re (vif.mem_re),
        .mem_wri (vif.mem_wri),
        .mask (vif.mask),
        .dev_sel (vif.dev_sel),
        .sram_wdata (vif.sram_wdata),
        .sram_mask (vif.sram_mask),
        .sram_we (vif.sram_we),
        .uart_tx_data (vif.uart_tx_data),
        .uart_tx_valid (vif.uart_tx_valid)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, lsu_store_top);
    end

    initial begin
        lsu_store_test test;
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
