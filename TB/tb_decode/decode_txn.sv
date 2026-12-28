// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    decode_s         deco;
    logic            rs1_used;
    logic            rs2_used;
    logic            jump_en;
} decode_out_t;

class decode_txn;
    // ---- input, được random ----
    rand logic [XLEN-1:0] ins;

    // ---- output của DUT, monitor điền ----
    decode_out_t out;

    // ---- KQ do ref model tính ----
    decode_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    decode_out_t direct;
    decode_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    // Mặc định chỉ random 9 opcode hợp lệ. SC_INVALID tắt constraint này
    constraint c_opcode {
        ins[6:0] inside {OPCODE_LOAD, OPCODE_STORE, OPCODE_BRANCH,
                         OPCODE_JAL,  OPCODE_JALR,  OPCODE_OP_IMM,
                         OPCODE_OP,   OPCODE_LUI,   OPCODE_AUIPC};
    }

    function void copy(decode_txn rhs);
        if (rhs == null) return;
        ins = rhs.ins;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function decode_txn clone();
        decode_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(decode_txn rhs);
        return {ins} === {rhs.ins};
    endfunction

    function string cover2string();
        return $sformatf("%s: ins=%0h",
                         name, ins);
    endfunction
endclass
