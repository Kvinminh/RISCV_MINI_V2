// Forward phải chọn đúng lệnh MỚI NHẤT ghi vào rs, x0 không bao giờ forward
module forward_fv
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input riscv_reg_e rs1, rs2,
    input for_info_t  ex, mem, wb
);
    for_sel_e id_a, id_b;
    forward_e ex_a, ex_b;
    forward_id u_id (.rs1_addr_i(rs1), .rs2_addr_i(rs2), .for_info_ex_i(ex), .for_info_mem_i(mem), .for_info_wb_i(wb),
                     .for_id_a_o(id_a), .for_id_b_o(id_b));
    forward_ex u_ex (.rs1_addr_i(rs1), .rs2_addr_i(rs2), .for_info_mem_i(mem), .for_info_wb_i(wb),
                     .for_ex_a_o(ex_a), .for_ex_b_o(ex_b));

    function automatic logic hit(input logic [4:0] rs, input logic en, input logic [4:0] rd);
        hit = en && rs != 0 && rs == rd;
    endfunction

    logic a_ex, a_mem, a_wb, b_ex, b_mem, b_wb;
    assign a_ex  = hit(rs1, ex.reg_en,  ex.rd_addr);
    assign a_mem = hit(rs1, mem.reg_en, mem.rd_addr);
    assign a_wb  = hit(rs1, wb.reg_en,  wb.rd_addr);
    assign b_ex  = hit(rs2, ex.reg_en,  ex.rd_addr);
    assign b_mem = hit(rs2, mem.reg_en, mem.rd_addr);
    assign b_wb  = hit(rs2, wb.reg_en,  wb.rd_addr);

    always_comb begin
        P1_id_a_ex  : assert ((id_a == RD_DATA_EX)  == a_ex);
        P1_id_a_mem : assert ((id_a == RD_DATA_MEM) == (a_mem && !a_ex));
        P1_id_a_wb  : assert ((id_a == RD_DATA_WB)  == (a_wb && !a_mem && !a_ex));
        P1_id_a_rf  : assert ((id_a == RS1_DATA_ID) == (!a_wb && !a_mem && !a_ex));
        P2_id_b_ex  : assert ((id_b == RD_DATA_EX)  == b_ex);
        P2_id_b_mem : assert ((id_b == RD_DATA_MEM) == (b_mem && !b_ex));
        P2_id_b_wb  : assert ((id_b == RD_DATA_WB)  == (b_wb && !b_mem && !b_ex));
        P2_id_b_rf  : assert ((id_b == RS2_DATA_ID) == (!b_wb && !b_mem && !b_ex));
        P3_ex_a_mem : assert ((ex_a == RD_MEM) == a_mem);
        P3_ex_a_wb  : assert ((ex_a == RD_WB)  == (a_wb && !a_mem));
        P3_ex_a_rf  : assert ((ex_a == RD_EX)  == (!a_wb && !a_mem));
        P4_ex_b_mem : assert ((ex_b == RD_MEM) == b_mem);
        P4_ex_b_wb  : assert ((ex_b == RD_WB)  == (b_wb && !b_mem));
        P4_ex_b_rf  : assert ((ex_b == RD_EX)  == (!b_wb && !b_mem));
    end
endmodule
