// import ex_stage_pkg::*;

class ex_stage_env;
    alu_ref_model      alu_r;
    ex_stage_ref       ex_r;
    ex_stage_agt      agents;
    ex_stage_sb scoreboard;   // chứa ref_model bên trong
    ex_stage_cov   coverage;
    // ex_stage_ref ref;
    //int num_txn;
    function new(virtual ex_stage_if vif, int num_txn);
        agents     = new(vif, num_txn);
        scoreboard = new(agents.mon2sb,alu_r,ex_r,num_txn);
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