// interface ex_stage_if(input logic clk);

//     id_ex_reg_t reg_ex;
//     for_info_t  for_info_mem;
//     for_info_t  for_info_wb;
//     logic [XLEN-1:0] alu_mem;
//     logic [XLEN-1:0] alu_wb;

//     ex_mem_reg_t ex_reg;
    

//     clocking drv_cb @(posedge clk );
//         default input #1step output #1;
//         output reg_ex,for_info_mem,for_info_wb,alu_mem,alu_wb;
//     endclocking 

//     clocking mon_cb @(posedge clk );
//         default input #1step output #1;
//         input reg_ex,for_info_mem,for_info_wb,alu_mem,alu_wb;
//         input ex_reg;
//     endclocking 

//     modport DRV( input clk, clonking drv_cb);
//     modport MON( input clk, clonking mon_cb);

// endinterface




interface ex_stage_if(input logic clk);
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;

    // ---------- Input của DUT ----------
    id_ex_reg_t      reg_ex;
    for_info_t       for_info_mem;
    for_info_t       for_info_wb;
    logic [XLEN-1:0] alu_mem;
    logic [XLEN-1:0] alu_wb;

    // ---------- Output port của DUT ----------
    ex_mem_reg_t     ex_reg;

    // ---------- Tín hiệu nội bộ (probe) ----------
    logic [1:0]      for_ex_a;
    logic [1:0]      for_ex_b;
    logic [XLEN-1:0] A;
    logic [XLEN-1:0] B;
    alu_ctrl_e       alu_ctrl;
    logic [31:0]     alu_result;

    // ---------- Clocking block cho monitor / driver sau này ----------
    clocking drv_cb @(posedge clk);
        default input #1step output #1;
        output reg_ex, for_info_mem, for_info_wb, alu_mem, alu_wb;
    endclocking

    clocking mon_cb @(posedge clk);
        default input #1step output #1;
        input reg_ex, for_info_mem, for_info_wb, alu_mem, alu_wb;
        input ex_reg, for_ex_a, for_ex_b, A, B, alu_ctrl,alu_result;
    endclocking

    modport DRV(clocking drv_cb, input clk);
    modport MON(clocking mon_cb, input clk);

endinterface