class id_stage_agt;

    mailbox #(id_stage_txn) gen2drv;
    mailbox #(id_stage_txn) gen2sb;
    mailbox #(id_stage_txn) mon2sb;
    mailbox #(id_stage_txn) mon2cov;

    id_stage_gene generator;
    id_stage_drv   driver;
    id_stage_mon   monitor;

    function new(virtual id_stage_if vif, int num_txn);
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
