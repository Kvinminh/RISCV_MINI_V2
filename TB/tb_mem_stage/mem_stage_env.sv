// import mem_stage_pkg::*;

class mem_stage_env;
    // alu_ref_model      alu_r;
    mem_stage_ref       mem_r;
    mem_stage_agt      agents;
    mem_stage_sb scoreboard;   // chứa ref_model bên trong
    mem_stage_cov   coverage;
    // mem_stage_ref ref;
    //int num_txn;
    function new(virtual mem_stage_if vif, int num_txn);
        agents     = new(vif, num_txn);
        scoreboard = new(mem_r,agents.mon2sb,num_txn);
        coverage   = new(agents.mon2cov);
    endfunction

    task run();
        fork
            agents.run();
            scoreboard.run();
            coverage.run();
        join_none

        @(scoreboard.done);   // scoreboard xử lý đủ num_txn
        #1;                   // chờ coverage sample nốt
        scoreboard.report();
        coverage.report();
    endtask
endclass