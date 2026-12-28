class if_stage_agt;

    mailbox #(if_stage_txn) gen2drv;
    mailbox #(if_stage_txn) gen2sb;
    mailbox #(if_stage_txn) mon2sb;
    mailbox #(if_stage_txn) mon2cov;

    if_stage_gene generator;
    if_stage_drv   driver;
    if_stage_mon   monitor;

    function new(virtual if_stage_if vif, int num_txn);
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
