// hazard là mạch tổ hợp: chứng minh với MỌI input
module hazard_fv
    import isa_pkg::*;
    import core_pkg::*;
(
    input riscv_reg_e rs1, rs2,
    input logic       rs1_used, rs2_used, jump_en, br_en, br_taken,
    input for_info_t  ex, mem
);
    hzd_ctrl_t h;
    hazard dut (
        .rs1_addr_i(rs1), .rs2_addr_i(rs2), .rs1_used_i(rs1_used), .rs2_used_i(rs2_used),
        .jump_en_i(jump_en), .br_en_i(br_en), .br_taken_i(br_taken),
        .for_info_ex_i(ex), .for_info_mem_i(mem), .hzd_ctrl_o(h)
    );

    // Đặc tả viết độc lập với RTL: khi nào giá trị cần ở ID/EX chưa sẵn sàng
    logic dep_ex, dep_mem, wait_data;
    assign dep_ex  = ex.reg_en  && ex.rd_addr  != 0 && ((rs1_used && rs1 == ex.rd_addr)  || (rs2_used && rs2 == ex.rd_addr));
    assign dep_mem = mem.reg_en && mem.rd_addr != 0 && ((rs1_used && rs1 == mem.rd_addr) || (rs2_used && rs2 == mem.rd_addr));
    assign wait_data = (dep_ex && ex.mem_re)                             // load-use
                    || ((br_en || jump_en) && dep_ex)                    // branch/JALR cần kết quả đang ở EX
                    || ((br_en || jump_en) && dep_mem && mem.mem_re);    // branch/JALR cần dữ liệu load ở MEM

    always_comb begin
        P1_stall_dung_luc   : assert (h.stall_pc == wait_data);
        P2_stall_dong_bo    : assert (h.stall_if_id == h.stall_pc && h.flush_id_ex == h.stall_pc);
        P3_khong_giu_va_xoa : assert (!(h.stall_if_id && h.flush_if_id));
        P4_flush_khi_nhay   : assert (h.flush_if_id == ((jump_en || (br_en && br_taken)) && !wait_data));
    end
endmodule
