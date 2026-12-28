class lsu_store_env;

    lsu_store_agt    agents;
    lsu_store_sb  scoreboard;     // chứa ref_model bên trong
    lsu_store_cov        coverage;

    function new(virtual lsu_store_if vif, int num_txn);
        agents     = new(vif, num_txn);
        scoreboard = new(agents.mon2sb, agents.gen2sb);
        coverage   = new(agents.mon2cov);
    endfunction

    task run();
        agents.generator.build();
        scoreboard.num_txn = agents.generator.total();
        if (scoreboard.num_txn == 0) $fatal(1, "[ENV] khong co txn nao de chay");

        agents.driver.reset();

        fork
            agents.run();
            coverage.run();
        join_none

        scoreboard.run();                                     // tự xong khi đủ num_txn
        wait (coverage.sample_cnt == scoreboard.num_txn);     // chờ coverage sample nốt
    endtask

    function void report();
        scoreboard.report();
        coverage.report();
    endfunction
endclass
