class hz_fwd_agt;

    mailbox #(hz_fwd_txn) gen2drv;
    mailbox #(hz_fwd_txn) gen2sb;
    mailbox #(hz_fwd_txn) mon2sb;
    mailbox #(hz_fwd_txn) mon2cov;

    hz_fwd_gene generator;
    hz_fwd_drv   driver;
    hz_fwd_mon   monitor;

    function new(virtual hz_fwd_if vif, int num_txn);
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
