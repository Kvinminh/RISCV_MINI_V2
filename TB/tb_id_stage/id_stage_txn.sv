// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    jump_t           jump;
    hzd_ctrl_t       hzd_ctrl;
    id_ex_reg_t      id_reg;
} id_stage_out_t;

class id_stage_txn;
    // ---- input, được random ----
    rand logic            rst_n;
    rand if_id_reg_t      reg_id;
    rand regfile_wb       wb;
    rand for_info_t       for_info_ex;
    rand for_info_t       for_info_mem;
    rand for_info_t       for_info_wb;
    rand logic [XLEN-1:0] alu_ex;
    rand logic [XLEN-1:0] alu_mem;
    rand logic [XLEN-1:0] alu_wb;
    // Các trường của lệnh, ghép lại thành reg_id trong post_randomize
    rand opcode_e     op;
    rand logic [4:0]  r1, r2, rd;
    rand logic [2:0]  f3;
    rand logic [6:0]  f7;
    rand logic [29:0] pc_word;
    rand logic [4:0]  rst_roll;       // 1/32 số txn là reset
    // ---- output của DUT, monitor điền ----
    id_stage_out_t out;

    // ---- KQ do ref model tính ----
    id_stage_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    id_stage_out_t direct;
    id_stage_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    constraint c_data {
        alu_ex dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        alu_mem dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        wb.rd_data dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
    }
    constraint c_rst { rst_n == (rst_roll != 0); }
    // Dùng x0..x5 để rs và rd hay trùng nhau, và regfile hay được đọc lại
    constraint c_addr {
        r1 <= 5; r2 <= 5; rd <= 5;
        for_info_ex.rd_addr <= 5; for_info_mem.rd_addr <= 5; wb.rd_addr <= 5;
    }
    // Stage WB: thông tin forward và cổng ghi regfile là của cùng một lệnh
    constraint c_wb {
        for_info_wb.rd_addr == wb.rd_addr;
        for_info_wb.reg_en  == wb.reg_en;
        alu_wb              == wb.rd_data;
    }
    constraint c_f3 {
        (op == OPCODE_BRANCH) -> f3 inside {3'b000, 3'b001, 3'b100, 3'b101, 3'b110, 3'b111};
        (op == OPCODE_LOAD)   -> f3 inside {3'b000, 3'b001, 3'b010, 3'b100, 3'b101};
        (op == OPCODE_JALR)   -> f3 == 3'b000;
    }

    function void post_randomize();
        reg_id.ins    = {f7, r2, r1, f3, rd, op};
        reg_id.pc_cur = {pc_word, 2'b00};
        reg_id.pc_4   = {pc_word, 2'b00} + 32'd4;
    endfunction

    function void copy(id_stage_txn rhs);
        if (rhs == null) return;
        rst_n = rhs.rst_n;
        reg_id = rhs.reg_id;
        wb = rhs.wb;
        for_info_ex = rhs.for_info_ex;
        for_info_mem = rhs.for_info_mem;
        for_info_wb = rhs.for_info_wb;
        alu_ex = rhs.alu_ex;
        alu_mem = rhs.alu_mem;
        alu_wb = rhs.alu_wb;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function id_stage_txn clone();
        id_stage_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(id_stage_txn rhs);
        return {rst_n, reg_id, wb, for_info_ex, for_info_mem, for_info_wb, alu_ex, alu_mem, alu_wb} === {rhs.rst_n, rhs.reg_id, rhs.wb, rhs.for_info_ex, rhs.for_info_mem, rhs.for_info_wb, rhs.alu_ex, rhs.alu_mem, rhs.alu_wb};
    endfunction

    function string cover2string();
        return $sformatf("%s: rst_n=%0h reg_id=%0h wb=%0h for_info_ex=%0h for_info_mem=%0h for_info_wb=%0h alu_ex=%0h alu_mem=%0h alu_wb=%0h",
                         name, rst_n, reg_id, wb, for_info_ex, for_info_mem, for_info_wb, alu_ex, alu_mem, alu_wb);
    endfunction
endclass
