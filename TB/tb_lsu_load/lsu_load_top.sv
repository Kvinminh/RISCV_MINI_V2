`timescale 1ns/1ps

module lsu_load_top;
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
    import lsu_load_pkg::*;

    logic clk;
    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    lsu_load_if vif(clk);

    lsu_load dut (
        .f3             (vif.f3),
        .addr           (vif.addr),
        .mem_re         (vif.mem_re),
        .mem_wri        (vif.mem_wri),
        .extension      (vif.extension),
        .sram_rdata     (vif.sram_rdata),
        .uart_rdata     (vif.uart_rdata),
        .mask           (vif.mask),
        .dev_sel        (vif.dev_sel),
        .rdata_raw      (vif.rdata_raw),
        .mem_rdata      (vif.mem_rdata)
    );

    lsu_load_assert u_lsu_load_assert (
        .clk (clk),
        .valid (vif.valid),
        .f3 (vif.f3),
        .addr (vif.addr),
        .mem_re (vif.mem_re),
        .mem_wri (vif.mem_wri),
        .extension (vif.extension),
        .sram_rdata (vif.sram_rdata),
        .uart_rdata (vif.uart_rdata),
        .mask (vif.mask),
        .dev_sel (vif.dev_sel),
        .rdata_raw (vif.rdata_raw),
        .mem_rdata (vif.mem_rdata)
    );

    initial begin
        $dumpfile("wave.vcd");
        $dumpvars(0, lsu_load_top);
    end

    initial begin
        lsu_load_test test;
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
