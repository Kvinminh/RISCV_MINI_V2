// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    hzd_ctrl_t       hzd_ctrl;
    logic [XLEN-1:0] pc_cur;
    if_id_reg_t      reg_id;
    id_ex_reg_t      reg_ex;
    ex_mem_reg_t     reg_mem;
    mem_wb_reg_t     reg_wb;
} ha_pipe_out_t;

class ha_pipe_txn;
    // ---- input, được random ----
    rand logic            rst_n;
    rand riscv_reg_e      rs1_addr;
    rand riscv_reg_e      rs2_addr;
    rand logic            rs1_used;
    rand logic            rs2_used;
    rand logic            jump_en;
    rand logic            br_en;
    rand logic            br_taken;
    rand for_info_t       for_info_ex;
    rand for_info_t       for_info_mem;
    rand logic [XLEN-1:0] pc_next;
    rand if_id_reg_t      if_reg;
    rand id_ex_reg_t      id_reg;
    rand ex_mem_reg_t     ex_reg;
    rand mem_wb_reg_t     mem_reg;
    rand bit near;
    // ---- output của DUT, monitor điền ----
    ha_pipe_out_t out;

    // ---- KQ do ref model tính ----
    ha_pipe_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    ha_pipe_out_t direct;
    ha_pipe_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    // Thanh ghi lấy trong nhóm nhỏ để rs và rd hay trùng nhau. near = 0 thì đủ x0..x31
    constraint c_addr {
        near -> (rs1_addr inside {[5'd0:5'd3]} && rs2_addr inside {[5'd0:5'd3]} &&
                  for_info_ex.rd_addr inside {[5'd0:5'd3]} && for_info_mem.rd_addr inside {[5'd0:5'd3]});
    }
    // Một lệnh không thể vừa là jump vừa là branch
    constraint c_jump_br { !(jump_en && br_en); }
    rand bit [4:0] rst_roll;                      // 1/32 số txn là reset
    constraint c_rst_n { rst_n == (rst_roll != 0); }
    constraint c_pc    { pc_next % 4 == 0; }

    function void copy(ha_pipe_txn rhs);
        if (rhs == null) return;
        rst_n = rhs.rst_n;
        rs1_addr = rhs.rs1_addr;
        rs2_addr = rhs.rs2_addr;
        rs1_used = rhs.rs1_used;
        rs2_used = rhs.rs2_used;
        jump_en = rhs.jump_en;
        br_en = rhs.br_en;
        br_taken = rhs.br_taken;
        for_info_ex = rhs.for_info_ex;
        for_info_mem = rhs.for_info_mem;
        pc_next = rhs.pc_next;
        if_reg = rhs.if_reg;
        id_reg = rhs.id_reg;
        ex_reg = rhs.ex_reg;
        mem_reg = rhs.mem_reg;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function ha_pipe_txn clone();
        ha_pipe_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(ha_pipe_txn rhs);
        return {rst_n, rs1_addr, rs2_addr, rs1_used, rs2_used, jump_en, br_en, br_taken, for_info_ex, for_info_mem, pc_next, if_reg, id_reg, ex_reg, mem_reg} === {rhs.rst_n, rhs.rs1_addr, rhs.rs2_addr, rhs.rs1_used, rhs.rs2_used, rhs.jump_en, rhs.br_en, rhs.br_taken, rhs.for_info_ex, rhs.for_info_mem, rhs.pc_next, rhs.if_reg, rhs.id_reg, rhs.ex_reg, rhs.mem_reg};
    endfunction

    function string cover2string();
        return $sformatf("%s: rst_n=%0h rs1_addr=%0h rs2_addr=%0h rs1_used=%0h rs2_used=%0h jump_en=%0h br_en=%0h br_taken=%0h for_info_ex=%0h for_info_mem=%0h pc_next=%0h if_reg=%0h id_reg=%0h ex_reg=%0h mem_reg=%0h",
                         name, rst_n, rs1_addr, rs2_addr, rs1_used, rs2_used, jump_en, br_en, br_taken, for_info_ex, for_info_mem, pc_next, if_reg, id_reg, ex_reg, mem_reg);
    endfunction
endclass
