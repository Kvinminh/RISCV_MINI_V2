class lsu_store_agt;

    mailbox #(lsu_store_txn) gen2drv;
    mailbox #(lsu_store_txn) gen2sb;
    mailbox #(lsu_store_txn) mon2sb;
    mailbox #(lsu_store_txn) mon2cov;

    lsu_store_gene generator;
    lsu_store_drv   driver;
    lsu_store_mon   monitor;

    function new(virtual lsu_store_if vif, int num_txn);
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
