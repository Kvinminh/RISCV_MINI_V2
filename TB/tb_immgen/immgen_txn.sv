// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    logic [XLEN-1:0] imm_out;
} immgen_out_t;

class immgen_txn;
    // ---- input, được random ----
    rand logic [XLEN-1:0] ins;
    rand immgen_sel_e     imm_sel;

    // ---- output của DUT, monitor điền ----
    immgen_out_t out;

    // ---- KQ do ref model tính ----
    immgen_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    immgen_out_t direct;
    immgen_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    // imm_sel phải khớp với opcode, giống như decode sinh ra
    constraint c_fmt {
        imm_sel inside {IMMGEN_I, IMMGEN_S, IMMGEN_B, IMMGEN_U, IMMGEN_J};
        (imm_sel == IMMGEN_I) -> ins[6:0] inside {OPCODE_OP_IMM, OPCODE_LOAD, OPCODE_JALR};
        (imm_sel == IMMGEN_S) -> ins[6:0] == OPCODE_STORE;
        (imm_sel == IMMGEN_B) -> ins[6:0] == OPCODE_BRANCH;
        (imm_sel == IMMGEN_U) -> ins[6:0] inside {OPCODE_LUI, OPCODE_AUIPC};
        (imm_sel == IMMGEN_J) -> ins[6:0] == OPCODE_JAL;
    }
    constraint c_order { solve imm_sel before ins; }

    function void copy(immgen_txn rhs);
        if (rhs == null) return;
        ins = rhs.ins;
        imm_sel = rhs.imm_sel;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function immgen_txn clone();
        immgen_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(immgen_txn rhs);
        return {ins, imm_sel} === {rhs.ins, rhs.imm_sel};
    endfunction

    function string cover2string();
        return $sformatf("%s: ins=%0h imm_sel=%0h",
                         name, ins, imm_sel);
    endfunction
endclass
