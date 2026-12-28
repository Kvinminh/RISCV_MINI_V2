// Toàn bộ output của DUT gom lại, để so sánh một lần
typedef struct packed {
    logic [XLEN-1:0] compare_a;
    logic [XLEN-1:0] compare_b;
    logic            br_taken;
    logic [XLEN-1:0] addr_a;
    logic [XLEN-1:0] addr_b;
    logic [XLEN-1:0] pc_jump;
} br_jump_out_t;

class br_jump_txn;
    // ---- input, được random ----
    rand logic [XLEN-1:0] rs1_data;
    rand logic [XLEN-1:0] rs2_data;
    rand logic [XLEN-1:0] alu_ex;
    rand logic [XLEN-1:0] alu_mem;
    rand logic [XLEN-1:0] alu_wb;
    rand for_sel_e        for_id_a;
    rand for_sel_e        for_id_b;
    rand f3_e             f3;
    rand logic            br_en;
    rand logic            jalr;
    rand logic [XLEN-1:0] pc_cur;
    rand logic [XLEN-1:0] imm;

    // ---- output của DUT, monitor điền ----
    br_jump_out_t out;

    // ---- KQ do ref model tính ----
    br_jump_out_t expected;

    // ---- KQ viết tay, chỉ direct test dùng ----
    string    name        = "RANDOM";
    bit       has_direct  = 0;
    br_jump_out_t direct;
    br_jump_out_t direct_mask = '1;      // bit = 0: VR này không quan tâm bit đó

    constraint c_data {
        rs1_data dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        rs2_data dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        alu_ex dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        alu_mem dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
        alu_wb dist {32'h0 := 2, 32'h1 := 2, 32'hFFFF_FFFF := 2, 32'h7FFF_FFFF := 2, 32'h8000_0000 := 2,
                [32'h2:32'h7FFF_FFFE] :/ 5, [32'h8000_0001:32'hFFFF_FFFE] :/ 5};
    }
    constraint c_sel {
        for_id_a inside {RS1_DATA_ID, RD_DATA_EX, RD_DATA_MEM, RD_DATA_WB};
        for_id_b inside {RS2_DATA_ID, RD_DATA_EX, RD_DATA_MEM, RD_DATA_WB};
    }
    // Một lệnh chỉ là branch hoặc JALR; f3 của branch chỉ có 6 giá trị
    constraint c_kind {
        !(br_en && jalr);
        br_en -> f3 inside {F3_000, F3_001, F3_100, F3_101, F3_110, F3_111};
    }
    constraint c_addr {
        pc_cur % 4 == 0;
        imm dist {32'h0 := 1, 32'h4 := 1, 32'hFFFF_FFFC := 1, [32'h1:32'hFFF] :/ 3, [32'hFFFF_F000:32'hFFFF_FFFF] :/ 3};
    }

    function void copy(br_jump_txn rhs);
        if (rhs == null) return;
        rs1_data = rhs.rs1_data;
        rs2_data = rhs.rs2_data;
        alu_ex = rhs.alu_ex;
        alu_mem = rhs.alu_mem;
        alu_wb = rhs.alu_wb;
        for_id_a = rhs.for_id_a;
        for_id_b = rhs.for_id_b;
        f3 = rhs.f3;
        br_en = rhs.br_en;
        jalr = rhs.jalr;
        pc_cur = rhs.pc_cur;
        imm = rhs.imm;
        out         = rhs.out;
        expected    = rhs.expected;
        name        = rhs.name;
        has_direct  = rhs.has_direct;
        direct      = rhs.direct;
        direct_mask = rhs.direct_mask;
    endfunction

    function br_jump_txn clone();
        br_jump_txn t = new();
        t.copy(this);
        return t;
    endfunction

    // 1 nếu input của hai txn giống hệt nhau
    function bit same_in(br_jump_txn rhs);
        return {rs1_data, rs2_data, alu_ex, alu_mem, alu_wb, for_id_a, for_id_b, f3, br_en, jalr, pc_cur, imm} === {rhs.rs1_data, rhs.rs2_data, rhs.alu_ex, rhs.alu_mem, rhs.alu_wb, rhs.for_id_a, rhs.for_id_b, rhs.f3, rhs.br_en, rhs.jalr, rhs.pc_cur, rhs.imm};
    endfunction

    function string cover2string();
        return $sformatf("%s: rs1_data=%0h rs2_data=%0h alu_ex=%0h alu_mem=%0h alu_wb=%0h for_id_a=%0h for_id_b=%0h f3=%0h br_en=%0h jalr=%0h pc_cur=%0h imm=%0h",
                         name, rs1_data, rs2_data, alu_ex, alu_mem, alu_wb, for_id_a, for_id_b, f3, br_en, jalr, pc_cur, imm);
    endfunction
endclass
