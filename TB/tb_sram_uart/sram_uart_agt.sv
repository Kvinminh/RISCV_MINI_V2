class sram_uart_agt;

    mailbox #(sram_uart_txn) gen2drv;
    mailbox #(sram_uart_txn) gen2sb;
    mailbox #(sram_uart_txn) mon2sb;
    mailbox #(sram_uart_txn) mon2cov;

    sram_uart_gene generator;
    sram_uart_drv   driver;
    sram_uart_mon   monitor;

    function new(virtual sram_uart_if vif, int num_txn);
        gen2drv = new();
        gen2sb  = new();
        mon2sb  = new();
        mon2cov = new();

        generator = new(gen2drv, gen2sb, num_txn);
        driver    = new(vif, gen2drv);
        monitor   = new(vif, mon2sb, mon2cov);
    endfunction

    task run();
        fork
            generator.run();
            driver.run();
            monitor.run();
        join_none
    endtask
endclass
