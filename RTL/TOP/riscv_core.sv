// Core RV32I 5 tầng: nối 5 stage và 4 thanh ghi pipeline.
// Bộ nhớ và ngoại vi nằm ngoài core (xem riscv_top).
module riscv_core
    import isa_pkg::*;
    import ctrl_pkg::*;
    import core_pkg::*;
(
    input  logic            clk,
    input  logic            rst_n,

    // Instruction memory (đọc tổ hợp)
    output logic [XLEN-1:0] imem_addr_o,
    input  logic [XLEN-1:0] imem_ins_i,

    // Data memory / ngoại vi (đọc tổ hợp)
    output logic [XLEN-1:0] dmem_addr_o,
    output dev_sel_e        dev_sel_o,
    input  logic [31:0]     sram_rdata_i,
    output logic [31:0]     sram_wdata_o,
    output logic [3:0]      sram_mask_o,
    output logic            sram_we_o,
    input  logic [31:0]     uart_rdata_i,
    output logic [7:0]      uart_tx_data_o,
    output logic            uart_tx_valid_o
);
    if_id_reg_t  if_reg, reg_id;
    id_ex_reg_t  id_reg, reg_ex;
    ex_mem_reg_t ex_reg, reg_mem;
    mem_wb_reg_t mem_reg, reg_wb;
    regfile_wb   wb;

    jump_t       jump;
    hzd_ctrl_t   hzd_ctrl;
    for_info_t   for_info_ex, for_info_mem, for_info_wb;

    // ============================================================
    // Forwarding
    // ============================================================
    assign for_info_ex = '{rd_addr: reg_ex.rd_addr,
                           mem_re:  reg_ex.mem_ctrl.dmem_re,
                           reg_en:  reg_ex.wb_ctrl.reg_en};

    assign for_info_wb = '{rd_addr: reg_wb.rd_addr,
                           mem_re:  1'b0,           // ở WB dữ liệu load đã có sẵn
                           reg_en:  reg_wb.wb_ctrl.reg_en};

    // JAL/JALR ghi pc+4 vào rd, còn kết quả ALU của chúng là địa chỉ đích.
    // Forward nhầm ALU thì branch/JALR đọc rd ngay tại đích nhảy sẽ sai.
    logic [XLEN-1:0] fwd_mem;
    assign fwd_mem = (reg_mem.wb_ctrl.sel_wb == PC4_MEM) ? reg_mem.pc_4 : reg_mem.alu;

    // ============================================================
    // IF
    // ============================================================
    if_stage u_if_stage (
        .clk                    (clk),
        .rst_n                  (rst_n),
        .stall_pc_i             (hzd_ctrl.stall_pc),
        .data_control_jump_id_i (jump),
        .ins_i                  (imem_ins_i),
        .if_reg_o               (if_reg)
    );
    assign imem_addr_o = if_reg.pc_cur;

    if_id_reg u_if_id_reg (
        .clk           (clk),
        .rst_n         (rst_n),
        .if_id_stall_i (hzd_ctrl.stall_if_id),
        .if_id_flush_i (hzd_ctrl.flush_if_id),
        .if_reg_i      (if_reg),
        .reg_id_o      (reg_id)
    );

    // ============================================================
    // ID
    // ============================================================
    id_stage u_id_stage (
        .clk            (clk),
        .rst_n          (rst_n),
        .reg_id_i       (reg_id),
        .wb_i           (wb),
        .for_info_ex_i  (for_info_ex),
        .for_info_mem_i (for_info_mem),
        .for_info_wb_i  (for_info_wb),
        .alu_ex_i       (ex_reg.alu),       // hazard luôn stall khi phụ thuộc EX, nên giá trị này không được dùng
        .alu_mem_i      (fwd_mem),
        .alu_wb_i       (wb.rd_data),
        .jump_o         (jump),
        .hzd_ctrl_o     (hzd_ctrl),
        .id_reg_i       (id_reg)
    );

    id_ex_reg u_id_ex_reg (
        .clk           (clk),
        .rst_n         (rst_n),
        .id_ex_flush_i (hzd_ctrl.flush_id_ex),
        .id_reg_i      (id_reg),
        .reg_ex_o      (reg_ex)
    );

    // ============================================================
    // EX
    // ============================================================
    ex_stage u_ex_stage (
        .reg_ex_i       (reg_ex),
        .for_info_mem_i (for_info_mem),
        .for_info_wb_i  (for_info_wb),
        .alu_mem_i      (fwd_mem),
        .alu_wb_i       (wb.rd_data),
        .ex_reg_o       (ex_reg)
    );

    ex_mem_reg u_ex_mem_reg (
        .clk       (clk),
        .rst_n     (rst_n),
        .ex_reg_i  (ex_reg),
        .reg_mem_o (reg_mem)
    );

    // ============================================================
    // MEM
    // ============================================================
    mem_stage u_mem_stage (
        .reg_mem_i       (reg_mem),
        .sram_rdata_i    (sram_rdata_i),
        .uart_rdata_i    (uart_rdata_i),
        .dev_sel_o       (dev_sel_o),
        .mem_reg_o       (mem_reg),
        .for_mem_reg_o   (for_info_mem),
        .sram_wdata_o    (sram_wdata_o),
        .sram_mask_o     (sram_mask_o),
        .sram_we_o       (sram_we_o),
        .uart_tx_data_o  (uart_tx_data_o),
        .uart_tx_valid_o (uart_tx_valid_o)
    );
    assign dmem_addr_o = reg_mem.alu;

    mem_wb_reg u_mem_wb_reg (
        .clk       (clk),
        .rst_n     (rst_n),
        .mem_reg_i (mem_reg),
        .reg_wb_o  (reg_wb)
    );

    // ============================================================
    // WB
    // ============================================================
    wb_stage u_wb_stage (
        .wb_i (reg_wb),
        .wb_o (wb)
    );

`ifdef FORMAL
    // ============================================================
    // Property cho SymbiYosys (make formal). Lệnh và dữ liệu đọc là bất kỳ.
    // ============================================================
    initial assume (!rst_n);

    logic            f_valid;                 // chu kỳ trước không reset
    logic            f_stall, f_flush, f_jump;
    logic [XLEN-1:0] f_pc, f_target;
    if_id_reg_t      f_reg_id;
    logic [1:0]      f_stall_cnt;             // số chu kỳ stall liên tiếp ngay trước đó

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            f_valid     <= 1'b0;
            f_stall_cnt <= '0;
        end
        else begin
            f_valid     <= 1'b1;
            f_stall_cnt <= !hzd_ctrl.stall_pc ? 2'd0 : (f_stall_cnt == 2'd3) ? 2'd3 : f_stall_cnt + 2'd1;
        end
    end
    always_ff @(posedge clk) begin
        f_stall  <= hzd_ctrl.stall_pc;
        f_flush  <= hzd_ctrl.flush_if_id;
        f_pc     <= if_reg.pc_cur;
        f_target <= jump.pc_jump;
        f_reg_id <= reg_id;
        f_jump   <= jump.jal || jump.jalr || (jump.br_en && jump.br_taken);
    end

    // Lệnh ở EX thật sự dùng rs1 / rs2
    logic f_use1, f_use2;
    assign f_use1 = (reg_ex.wb_ctrl.reg_en || reg_ex.mem_ctrl.dmem_wri) && reg_ex.ex_ctrl.sel_a == RS1_EX;
    assign f_use2 = reg_ex.mem_ctrl.dmem_wri || (reg_ex.wb_ctrl.reg_en && reg_ex.ex_ctrl.sel_b == RS2_EX);

    always @(posedge clk) if (rst_n) begin
        // Không treo: stall liên tiếp tối đa 2 chu kỳ
        P1_stall_toi_da_2 : assert (!(hzd_ctrl.stall_pc && f_stall_cnt >= 2));

        // MEM đang là load thì dữ liệu chưa có, EX không được forward từ đó
        P2_load_use_rs1 : assert (!(f_use1 && reg_mem.mem_ctrl.dmem_re && reg_ex.rs1_addr != 0
                                    && reg_ex.rs1_addr == reg_mem.rd_addr));
        P2_load_use_rs2 : assert (!(f_use2 && reg_mem.mem_ctrl.dmem_re && reg_ex.rs2_addr != 0
                                    && reg_ex.rs2_addr == reg_mem.rd_addr));

        // PC không bao giờ lẻ
        P3_pc_chan : assert (!if_reg.pc_cur[0] && !reg_id.pc_cur[0]);

        if (f_valid) begin
            P4_stall_giu_nguyen : assert (!f_stall || (if_reg.pc_cur == f_pc && reg_id == f_reg_id));
            P5_nhay_dung_dich   : assert (!(f_jump && !f_stall) || if_reg.pc_cur == f_target);
            P6_xoa_lenh_sai     : assert (!f_flush || reg_id == '0);
            P7_chay_tuan_tu     : assert (f_stall || f_jump || if_reg.pc_cur == f_pc + 32'd4);
            P8_stall_chen_bubble: assert (!f_stall || reg_ex == '0);
        end
    end
`endif
endmodule
