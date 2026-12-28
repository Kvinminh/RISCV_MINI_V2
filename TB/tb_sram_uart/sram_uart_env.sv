class sram_uart_env;

    sram_uart_agt    agents;
    sram_uart_sb  scoreboard;     // chứa ref_model bên trong
    sram_uart_cov        coverage;

    function new(virtual sram_uart_if vif, int num_txn);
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
