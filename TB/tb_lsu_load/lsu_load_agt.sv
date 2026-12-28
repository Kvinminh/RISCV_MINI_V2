class lsu_load_agt;

    mailbox #(lsu_load_txn) gen2drv;
    mailbox #(lsu_load_txn) gen2sb;
    mailbox #(lsu_load_txn) mon2sb;
    mailbox #(lsu_load_txn) mon2cov;

    lsu_load_gene generator;
    lsu_load_drv   driver;
    lsu_load_mon   monitor;

    function new(virtual lsu_load_if vif, int num_txn);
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
