class wb_stage_agt;

    mailbox #(wb_stage_txn) gen2drv;
    mailbox #(wb_stage_txn) gen2sb;
    mailbox #(wb_stage_txn) mon2sb;
    mailbox #(wb_stage_txn) mon2cov;

    wb_stage_gene generator;
    wb_stage_drv   driver;
    wb_stage_mon   monitor;

    function new(virtual wb_stage_if vif, int num_txn);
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
