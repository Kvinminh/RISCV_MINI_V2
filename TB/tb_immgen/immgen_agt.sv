class immgen_agt;

    mailbox #(immgen_txn) gen2drv;
    mailbox #(immgen_txn) gen2sb;
    mailbox #(immgen_txn) mon2sb;
    mailbox #(immgen_txn) mon2cov;

    immgen_gene generator;
    immgen_drv   driver;
    immgen_mon   monitor;

    function new(virtual immgen_if vif, int num_txn);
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
