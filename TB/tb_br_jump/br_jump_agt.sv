class br_jump_agt;

    mailbox #(br_jump_txn) gen2drv;
    mailbox #(br_jump_txn) gen2sb;
    mailbox #(br_jump_txn) mon2sb;
    mailbox #(br_jump_txn) mon2cov;

    br_jump_gene generator;
    br_jump_drv   driver;
    br_jump_mon   monitor;

    function new(virtual br_jump_if vif, int num_txn);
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
