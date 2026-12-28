// Theo dõi 1 thanh ghi bất kỳ (công cụ tự chọn): luôn đọc ra giá trị ghi gần nhất
module regfile_fv
    import isa_pkg::*;
    import core_pkg::*;
(
    input logic       clk, rst_n,
    input riscv_reg_e rs1,
    input regfile_wb  wb
);
    (* anyconst *) logic [4:0] a;          // địa chỉ được theo dõi, giữ nguyên suốt
    logic [31:0] d1, d2, shadow;

    regfile dut (.clk(clk), .rst_n(rst_n), .rs1_addr_i(rs1), .rs2_addr_i(riscv_reg_e'(a)),
                 .wb_i(wb), .rs1_data_o(d1), .rs2_data_o(d2));

    initial assume (!rst_n);

    logic hit;
    assign hit = wb.reg_en && wb.rd_addr == a && a != 0;

    always_ff @(posedge clk or negedge rst_n)
        if (!rst_n)   shadow <= '0;
        else if (hit) shadow <= wb.rd_data;

    always @(posedge clk) if (rst_n) begin
        P1_doc_dung      : assert (d2 == (hit ? wb.rd_data : shadow));
        P2_hai_cong_nhau : assert (!(rs1 == a) || d1 == d2);
        P3_x0            : assert (rs1 != 0 || d1 == 0);
    end
endmodule
