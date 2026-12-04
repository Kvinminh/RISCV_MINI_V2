// class ex_stage_drv;
//     virtual ex_stage_if.DRV vif;
//     mailbox #(ex_stage_txn) gen2drv;
//     int num_txn;

//     function new(
//         virtual ex_stage_if.DRV vif,
//         mailbox #(ex_stage_txn) gen2drv,
//         int num_txn
//     );
//         this.vif      = vif;
//         this.gen2drv  = gen2drv;
//         this.num_txn  = num_txn;
//     endfunction

//     task reset();
//         vif.reg_ex       = '0;
//         vif.for_info_mem = '0;
//         vif.for_info_wb  = '0;
//         vif.alu_mem      = '0;
//         vif.alu_wb       = '0;
//         // vif.alu_mem      = '0;
//         // vif.pc4_mem      = '0;
//         // vif.sel_wb_mem   = PC4_MEM;
//         // vif.rd_data_wb   = '0;
//         repeat(3) @(negedge vif.clk);
//     endtask

//     task run();
//         ex_stage_txn txn;
//         repeat(num_txn) begin
//             gen2drv.get(txn);
//             @(negedge vif.clk);
//             vif.reg_ex       = txn.reg_ex;
//             vif.for_info_mem = txn.for_info_mem;
//             vif.for_info_wb  = txn.for_info_wb;
//             vif.alu_mem      = txn.alu_mem;
//             vif.alu_wb       = txn.alu_wb;

//             // vif.pc4_mem      = txn.pc4_mem;
//             // vif.sel_wb_mem   = txn.sel_wb_mem;
//             // vif.rd_data_wb   = txn.rd_data_wb;
//         end
//     endtask
// endclass






class ex_stage_drv;
    virtual ex_stage_if.DRV vif;
    mailbox #(ex_stage_txn) gen2drv;
    int num_txn;


    function new(
        virtual ex_stage_if.DRV vif,
        mailbox #(ex_stage_txn) gen2drv,
        int num_txn
    );
        this.vif = vif;
        this.gen2drv = gen2drv;
        this.num_txn = num_txn;
    endfunction


    task reset(); 
        vif.reg_ex = '0;
        vif.for_info_mem = '0;
        vif.for_info_wb = '0;
        vif.alu_mem = '0;
        vif.alu_wb = '0;
    endtask


    task run();
        ex_stage_txn txn;
        repeat(num_txn) begin
            gen2drv.get(txn);
            @(negedge vif.clk);
                vif.reg_ex = txn.reg_ex;
                vif.for_info_mem = txn.for_info_mem;
                vif.for_info_wb = txn.for_info_wb;
                vif.alu_mem = txn.alu_mem;
                vif.alu_wb = txn.alu_wb;
        end
    endtask
endclass