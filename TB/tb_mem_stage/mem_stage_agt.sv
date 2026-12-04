// import mem_stage_pkg::*;

class mem_stage_agt;
    virtual mem_stage_if vif;

    mailbox #(mem_stage_txn) gen2drv;
    mailbox #(mem_stage_txn) mon2sb;
    mailbox #(mem_stage_txn) mon2cov;

    mem_stage_gene generator;
    mem_stage_drv    driver;
    mem_stage_mon  monitor;

    function new(virtual mem_stage_if vif, int num_txn);
        this.vif = vif;

        gen2drv = new();
        mon2sb  = new();
        mon2cov = new();

        generator = new(gen2drv, num_txn);
        driver    = new(vif.DRV, gen2drv,num_txn);
        monitor   = new(vif.MON, mon2sb, mon2cov, num_txn);  // bỏ ref_model
    endfunction

    task run();
        fork
            generator.run();
            driver.run();
            monitor.run();
        join_none
    endtask
endclass
