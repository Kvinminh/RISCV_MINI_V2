// Vùng giá trị của toán hạng
typedef enum {
    ZERO, ONE, ALL_ONE, MAX_POS, MIN_NEG,   // giá trị biên
    PATTERN_A, PATTERN_5,                   // AAAA_AAAA / 5555_5555
    LOW, MID, HIGH,                         // số nhỏ 0..31, hợp với shamt
    WALK_1,                                 // chỉ có đúng 1 bit = 1
    FULL                                    // 32 bit bất kỳ
} range_e;

class alu_txn;
    // ---- input, được random ----
    rand range_e          a_range, b_range;
    rand alu_ctrl_e       alu_ctrl;
    rand bit [XLEN-1:0]   A;
    rand bit [XLEN-1:0]   B;

    // ---- output của DUT, monitor điền ----
    logic [XLEN-1:0]      alu;

    // ---- KQ do ref model tính ----
    logic [XLEN-1:0]      expected_alu;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string                name       = "RANDOM";
    bit                   has_direct = 0;
    logic [XLEN-1:0]      direct_alu;

    // Mã ngoài enum để direct test kiểm tra
    constraint c_alu {
        alu_ctrl inside {ALU_ADD, ALU_SUB, ALU_SLL, ALU_XOR,
                         ALU_SRL, ALU_OR, ALU_AND,
                         ALU_SLT, ALU_SLTU, ALU_SRA};
    }

    constraint c_A_val {
        (a_range == ZERO)      -> A == 32'h0000_0000;
        (a_range == ONE)       -> A == 32'h0000_0001;
        (a_range == ALL_ONE)   -> A == 32'hFFFF_FFFF;
        (a_range == MAX_POS)   -> A == 32'h7FFF_FFFF;
        (a_range == MIN_NEG)   -> A == 32'h8000_0000;
        (a_range == PATTERN_A) -> A == 32'hAAAA_AAAA;
        (a_range == PATTERN_5) -> A == 32'h5555_5555;
        (a_range == LOW)       -> A inside {[0:9]};
        (a_range == MID)       -> A inside {[10:24]};
        (a_range == HIGH)      -> A inside {[25:31]};
        (a_range == WALK_1)    -> (A != 0 && (A & (A - 1)) == 0);
    }

    constraint c_B_val {
        (b_range == ZERO)      -> B == 32'h0000_0000;
        (b_range == ONE)       -> B == 32'h0000_0001;
        (b_range == ALL_ONE)   -> B == 32'hFFFF_FFFF;
        (b_range == MAX_POS)   -> B == 32'h7FFF_FFFF;
        (b_range == MIN_NEG)   -> B == 32'h8000_0000;
        (b_range == PATTERN_A) -> B == 32'hAAAA_AAAA;
        (b_range == PATTERN_5) -> B == 32'h5555_5555;
        (b_range == LOW)       -> B inside {[0:9]};
        (b_range == MID)       -> B inside {[10:24]};
        (b_range == HIGH)      -> B inside {[25:31]};
        (b_range == WALK_1)    -> (B != 0 && (B & (B - 1)) == 0);
    }

    // Chọn range trước rồi mới chọn giá trị, để các range ra đều nhau
    constraint c_order {
        solve a_range before A;
        solve b_range before B;
    }

    function void copy(alu_txn rhs);
        if (rhs == null) return;
        a_range      = rhs.a_range;
        b_range      = rhs.b_range;
        alu_ctrl     = rhs.alu_ctrl;
        A            = rhs.A;
        B            = rhs.B;
        alu          = rhs.alu;
        expected_alu = rhs.expected_alu;
        name         = rhs.name;
        has_direct   = rhs.has_direct;
        direct_alu   = rhs.direct_alu;
    endfunction

    function alu_txn clone();
        alu_txn t = new();
        t.copy(this);
        return t;
    endfunction

    function string cover2string();
        return $sformatf("%s: ctrl=%0d(%s) A=%08h B=%08h",
                         name, alu_ctrl, alu_ctrl.name(), A, B);
    endfunction
endclass