class ha_pipe_agt;

    mailbox #(ha_pipe_txn) gen2drv;
    mailbox #(ha_pipe_txn) gen2sb;
    mailbox #(ha_pipe_txn) mon2sb;
    mailbox #(ha_pipe_txn) mon2cov;

    ha_pipe_gene generator;
    ha_pipe_drv   driver;
    ha_pipe_mon   monitor;

    function new(virtual ha_pipe_if vif, int num_txn);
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
