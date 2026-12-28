// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    hzd_ctrl_t  hzd_ctrl;
    for_sel_e   for_id_a;
    for_sel_e   for_id_b;
    forward_e   for_ex_a;
    forward_e   for_ex_b;
} hz_fwd_out_t;

class hz_fwd_txn;
    // ---- input, được random ----
    rand riscv_reg_e rs1_addr;
    rand riscv_reg_e rs2_addr;
    rand logic       rs1_used;
    rand logic       rs2_used;
    rand logic       jump_en;
    rand logic       br_en;
    rand logic       br_taken;
    rand for_info_t  for_info_ex;
    rand for_info_t  for_info_mem;
    rand for_info_t  for_info_wb;
    rand bit near;
    // ---- output của DUT, monitor điền ----
    hz_fwd_out_t out;

    // ---- KQ do ref model tính ----
    hz_fwd_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    hz_fwd_out_t direct;
    hz_fwd_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    // Thanh ghi lấy trong nhóm nhỏ để rs và rd hay trùng nhau. near = 0 thì đủ x0..x31
    constraint c_addr {
        near -> (rs1_addr inside {[5'd0:5'd3]} && rs2_addr inside {[5'd0:5'd3]} &&
                  for_info_ex.rd_addr inside {[5'd0:5'd3]} && for_info_mem.rd_addr inside {[5'd0:5'd3]});
    }
    // Một lệnh không thể vừa là jump vừa là branch
    constraint c_jump_br { !(jump_en && br_en); }
    constraint c_wb { near -> for_info_wb.rd_addr inside {[5'd0:5'd3]}; }

    function void copy(hz_fwd_txn rhs);
        if (rhs == null) return;
        rs1_addr = rhs.rs1_addr;
        rs2_addr = rhs.rs2_addr;
        rs1_used = rhs.rs1_used;
        rs2_used = rhs.rs2_used;
        jump_en = rhs.jump_en;
        br_en = rhs.br_en;
        br_taken = rhs.br_taken;
        for_info_ex = rhs.for_info_ex;
        for_info_mem = rhs.for_info_mem;
        for_info_wb = rhs.for_info_wb;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function hz_fwd_txn clone();
        hz_fwd_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(hz_fwd_txn rhs);
        return {rs1_addr, rs2_addr, rs1_used, rs2_used, jump_en, br_en, br_taken, for_info_ex, for_info_mem, for_info_wb} === {rhs.rs1_addr, rhs.rs2_addr, rhs.rs1_used, rhs.rs2_used, rhs.jump_en, rhs.br_en, rhs.br_taken, rhs.for_info_ex, rhs.for_info_mem, rhs.for_info_wb};
    endfunction

    function string cover2string();
        return $sformatf("%s: rs1_addr=%0h rs2_addr=%0h rs1_used=%0h rs2_used=%0h jump_en=%0h br_en=%0h br_taken=%0h for_info_ex=%0h for_info_mem=%0h for_info_wb=%0h",
                         name, rs1_addr, rs2_addr, rs1_used, rs2_used, jump_en, br_en, br_taken, for_info_ex, for_info_mem, for_info_wb);
    endfunction
endclass
