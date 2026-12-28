// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    alu_ctrl_e       alu_ctrl;
    logic [XLEN-1:0] A;
    logic [XLEN-1:0] B;
    ex_mem_reg_t     ex_reg;
} ex_stage_out_t;

class ex_stage_txn;
    // ---- input, được random ----
    rand id_ex_reg_t      reg_ex;
    rand for_info_t       for_info_mem;
    rand for_info_t       for_info_wb;
    rand logic [XLEN-1:0] alu_mem;
    rand logic [XLEN-1:0] alu_wb;

    // ---- output của DUT, monitor điền ----
    ex_stage_out_t out;

    // ---- KQ do ref model tính ----
    ex_stage_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    ex_stage_out_t direct;
    ex_stage_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    constraint c_data {
        reg_ex.rs1_data dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        reg_ex.rs2_data dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        alu_mem dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        alu_wb dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
    }
    constraint c_ctrl {
        reg_ex.ex_ctrl.alu_op inside {ALU_ADD_SUB, ALU_RTYPE, ALU_ITYPE};
        reg_ex.ex_ctrl.sel_a  inside {RS1_EX, PC_CUR_EX, ZERO_EX};
        reg_ex.ex_ctrl.sel_b  inside {RS2_EX, IMM_EX};
    }
    // Dùng x0..x3 để forward xảy ra thường xuyên
    constraint c_addr {
        reg_ex.rs1_addr <= 3; reg_ex.rs2_addr <= 3;
        for_info_mem.rd_addr <= 3; for_info_wb.rd_addr <= 3;
    }

    function void copy(ex_stage_txn rhs);
        if (rhs == null) return;
        reg_ex = rhs.reg_ex;
        for_info_mem = rhs.for_info_mem;
        for_info_wb = rhs.for_info_wb;
        alu_mem = rhs.alu_mem;
        alu_wb = rhs.alu_wb;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function ex_stage_txn clone();
        ex_stage_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(ex_stage_txn rhs);
        return {reg_ex, for_info_mem, for_info_wb, alu_mem, alu_wb} === {rhs.reg_ex, rhs.for_info_mem, rhs.for_info_wb, rhs.alu_mem, rhs.alu_wb};
    endfunction

    function string cover2string();
        return $sformatf("%s: reg_ex=%0h for_info_mem=%0h for_info_wb=%0h alu_mem=%0h alu_wb=%0h",
                         name, reg_ex, for_info_mem, for_info_wb, alu_mem, alu_wb);
    endfunction
endclass
