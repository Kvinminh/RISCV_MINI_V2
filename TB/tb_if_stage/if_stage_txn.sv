// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    if_id_reg_t      if_reg;
} if_stage_out_t;

class if_stage_txn;
    // ---- input, được random ----
    rand logic            rst_n;
    rand logic            stall_pc;
    rand jump_t           jump;
    rand logic [XLEN-1:0] ins;

    // ---- output của DUT, monitor điền ----
    if_stage_out_t out;

    // ---- KQ do ref model tính ----
    if_stage_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    if_stage_out_t direct;
    if_stage_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    constraint c_rst_n { rst_n    dist {1'b1 := 97, 1'b0 := 3}; }
    constraint c_stall { stall_pc dist {1'b0 := 80, 1'b1 := 20}; }
    // Mỗi lúc chỉ có 1 loại lệnh nhảy
    constraint c_kind {
        !(jump.jal && jump.jalr);
        !(jump.jal && jump.br_en);
        !(jump.jalr && jump.br_en);
    }
    // Địa chỉ lệnh luôn chia hết cho 4: random theo word rồi ghép 2 bit 0
    rand bit [29:0] word;
    constraint c_addr {
        jump.pc_jump == {word, 2'b00};
        word dist {30'h0 := 1, 30'h1FFF_FFFF := 1, 30'h2000_0000 := 1, 30'h3FFF_FFFF := 1,
                   [30'h1:30'h3F] :/ 1, [30'h40:30'h1FFF_FFFE] :/ 2,
                   [30'h2000_0001:30'h3FFF_FFBF] :/ 2, [30'h3FFF_FFC0:30'h3FFF_FFFE] :/ 1};
    }

    function void copy(if_stage_txn rhs);
        if (rhs == null) return;
        rst_n = rhs.rst_n;
        stall_pc = rhs.stall_pc;
        jump = rhs.jump;
        ins = rhs.ins;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function if_stage_txn clone();
        if_stage_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(if_stage_txn rhs);
        return {rst_n, stall_pc, jump, ins} === {rhs.rst_n, rhs.stall_pc, rhs.jump, rhs.ins};
    endfunction

    function string cover2string();
        return $sformatf("%s: rst_n=%0h stall_pc=%0h jump=%0h ins=%0h",
                         name, rst_n, stall_pc, jump, ins);
    endfunction
endclass
