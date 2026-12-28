`timescale 1ns/1ps

module sram_uart_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import sram_uart_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    sram_uart_if vif(clk);

    sram_uart dut (
        .clk            (clk),
        .addr           (vif.addr),
        .rs2_data       (vif.rs2_data),
        .mem_wri        (vif.mem_wri),
        .mask           (vif.mask),
        .dev_sel        (vif.dev_sel),
        .rdata_raw      (vif.rdata_raw),
        .uart_tx_valid  (vif.uart_tx_valid),
        .uart_tx_data   (vif.uart_tx_data)
    );

    sram_uart_assert u_sram_uart_assert (
        .clk (clk),
        .valid (vif.valid),
        .addr (vif.addr),
        .rs2_data (vif.rs2_data),
        .mem_wri (vif.mem_wri),
        .mask (vif.mask),
        .dev_sel (vif.dev_sel),
        .rdata_raw (vif.rdata_raw),
        .uart_tx_valid (vif.uart_tx_valid),
        .uart_tx_data (vif.uart_tx_data)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, sram_uart_top);
    end

    initial begin
        sram_uart_test test;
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
