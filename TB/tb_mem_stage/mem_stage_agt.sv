class mem_stage_agt;

    mailbox #(mem_stage_txn) gen2drv;
    mailbox #(mem_stage_txn) gen2sb;
    mailbox #(mem_stage_txn) mon2sb;
    mailbox #(mem_stage_txn) mon2cov;

    mem_stage_gene generator;
    mem_stage_drv   driver;
    mem_stage_mon   monitor;

    function new(virtual mem_stage_if vif, int num_txn);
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
