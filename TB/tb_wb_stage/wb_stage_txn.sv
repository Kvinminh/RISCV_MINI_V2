// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    regfile_wb   wb;
} wb_stage_out_t;

class wb_stage_txn;
    // ---- input, được random ----
    rand mem_wb_reg_t reg_wb;

    // ---- output của DUT, monitor điền ----
    wb_stage_out_t out;

    // ---- KQ do ref model tính ----
    wb_stage_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    wb_stage_out_t direct;
    wb_stage_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    constraint c_data {
        reg_wb.alu_result dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        reg_wb.mem_rdata dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        reg_wb.pc_4 % 4 == 0;
    }
    constraint c_sel { reg_wb.wb_ctrl.sel_wb inside {PC4_MEM, ALU_MEM, MEM_RDATA}; }

    function void copy(wb_stage_txn rhs);
        if (rhs == null) return;
        reg_wb = rhs.reg_wb;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function wb_stage_txn clone();
        wb_stage_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(wb_stage_txn rhs);
        return {reg_wb} === {rhs.reg_wb};
    endfunction

    function string cover2string();
        return $sformatf("%s: reg_wb=%0h",
                         name, reg_wb);
    endfunction
endclass
